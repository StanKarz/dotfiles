#!/bin/bash
# install-tools-intel.sh — the Brewfile, for Intel Macs.
#
# Homebrew's installer refuses Intel Macs ("Homebrew on macOS is only supported
# on Apple Silicon processors!"), so on x86_64 this installs the same tools from
# each project's own release builds into ~/.local/bin. No sudo needed.
#
# Re-run it to update: each tool's installed release tag is recorded under
# ~/.local/share/dotfiles-tools, and a tool already on the latest tag is
# skipped. FORCE=1 reinstalls everything.
#
# Gaps compared with the Brewfile:
#   eza    no macOS builds are published; lsd stands in (`lt` uses whichever exists)
#   broot  its macOS builds are Apple Silicon only; skipped
#   tmux   ships source only; built here against static libevent and utf8proc,
#          and jemalloc as ~/.local/lib/libjemalloc.2.dylib (several minutes)
set -euo pipefail

[[ $(uname -m) == x86_64 ]] || { echo "This is for Intel Macs; on Apple Silicon use: brew bundle --file ~/dotfiles/Brewfile" >&2; exit 1; }

BIN="$HOME/.local/bin"
STATE="$HOME/.local/share/dotfiles-tools"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$BIN" "$STATE"
FORCE=${FORCE:-0}

# The /releases/latest page redirects to /releases/tag/<tag>: reading the tag
# off the redirect needs no API token and no JSON parsing.
latest_tag() { curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" | sed 's#.*/tag/##'; }
dl() { curl -fsSL --retry 2 -o "$WORK/$3" "https://github.com/$1/releases/download/$2/$3"; }   # repo tag file

verify() {   # file expected-sha256
    local got; got=$(shasum -a 256 "$WORK/$1" | awk '{print $1}')
    [[ -n $2 && $got == "$2" ]] || { echo "checksum mismatch for $1 (expected '$2', got $got)" >&2; exit 1; }
}
sum_for() {  # sums-file asset → hash; handles both "hash  name" and "hash *name"
    awk -v f="$2" '{ n = $2; sub(/^\*/, "", n) } n == f { print $1; exit }' "$WORK/$1"
}

up_to_date() {   # name tag
    if [[ $FORCE != 1 && -f $STATE/$1 && $(<"$STATE/$1") == "$2" ]]; then
        echo "  $1 $2 (up to date)"; return 0
    fi
    return 1
}
mark() { echo "$2" > "$STATE/$1"; echo "  $1 $2 installed"; }

# gh_tool NAME REPO ASSET SUMS BIN...
#   ASSET  release file name; {v} is replaced by the tag without its leading v
#   SUMS   none | sidecar (ASSET.sha256 next to it) | name of a checksums file ({v} allowed)
#   BIN    executables to copy out of the archive into ~/.local/bin
gh_tool() {
    local name=$1 repo=$2 tmpl=$3 sums=$4; shift 4
    local tag v asset x b p
    tag=$(latest_tag "$repo"); v=${tag#v}
    up_to_date "$name" "$tag" && return 0
    asset=${tmpl//\{v\}/$v}
    dl "$repo" "$tag" "$asset"
    case $sums in
        none) ;;
        sidecar) dl "$repo" "$tag" "$asset.sha256"
                 verify "$asset" "$(awk '{print $1; exit}' "$WORK/$asset.sha256")" ;;
        *)       sums=${sums//\{v\}/$v}; dl "$repo" "$tag" "$sums"
                 verify "$asset" "$(sum_for "$sums" "$asset")" ;;
    esac
    x="$WORK/$name"; mkdir -p "$x"
    case $asset in
        *.zip) unzip -q "$WORK/$asset" -d "$x" ;;
        *)     tar -xzf "$WORK/$asset" -C "$x" ;;
    esac
    for b in "$@"; do
        p=$(find "$x" -type f -name "$b" -perm -u+x | head -1)
        [[ -n $p ]] || { echo "$b not found inside $asset" >&2; exit 1; }
        install -m 755 "$p" "$BIN/$b"
    done
    mark "$name" "$tag"
}

install_tmux() {
    local tag ev evdir u8 jm jobs
    tag=$(latest_tag tmux/tmux)
    up_to_date tmux "$tag" && return 0
    ev=$(latest_tag libevent/libevent)          # e.g. release-2.1.13-stable
    evdir="libevent-${ev#release-}"
    u8=$(latest_tag JuliaStrings/utf8proc)      # e.g. v2.12.0
    jm=$(latest_tag jemalloc/jemalloc)          # e.g. 5.4.0
    jobs=$(sysctl -n hw.ncpu)
    echo "  building $evdir, utf8proc $u8, jemalloc $jm and tmux $tag from source (several minutes)..."
    dl libevent/libevent "$ev" "$evdir.tar.gz"
    dl tmux/tmux "$tag" "tmux-$tag.tar.gz"
    curl -fsSL --retry 2 -o "$WORK/utf8proc.tar.gz" "https://github.com/JuliaStrings/utf8proc/archive/refs/tags/$u8.tar.gz"
    dl jemalloc/jemalloc "$jm" "jemalloc-$jm.tar.bz2"
    # libevent and utf8proc go into a throwaway prefix and are linked
    # statically, so there is no dylib to keep track of. utf8proc: tmux requires
    # choosing it explicitly on macOS, whose own Unicode width tables are poor
    # (emoji and other wide characters would misalign).
    ( cd "$WORK" && mkdir utf8proc && tar -xzf utf8proc.tar.gz -C utf8proc --strip-components 1 && cd utf8proc &&
      make -j"$jobs" libutf8proc.a > "$WORK/utf8proc.log" 2>&1 &&
      mkdir -p "$WORK/deps/lib" "$WORK/deps/include" &&
      cp libutf8proc.a "$WORK/deps/lib/" && cp utf8proc.h "$WORK/deps/include/" ) ||
        { tail -20 "$WORK/utf8proc.log" >&2; exit 1; }
    # jemalloc: tmux insists on choosing it on macOS too, because macOS's
    # calloc does not always zero memory; loaded, jemalloc replaces the default
    # malloc zone. It has to be the shared library (as Homebrew does it): linked
    # statically, the tmux server segfaults in je_free right after it forks.
    # So the dylib lives in ~/.local/lib, and only its header goes in deps/.
    ( cd "$WORK" && tar -xjf "jemalloc-$jm.tar.bz2" && cd "jemalloc-$jm" &&
      ./configure --prefix="$HOME/.local" --disable-cxx > "$WORK/jemalloc.log" 2>&1 &&
      make -j"$jobs" build_lib_shared >> "$WORK/jemalloc.log" 2>&1 &&
      make install_lib_shared >> "$WORK/jemalloc.log" 2>&1 &&
      mkdir -p "$WORK/deps/include/jemalloc" && cp include/jemalloc/jemalloc.h "$WORK/deps/include/jemalloc/" ) ||
        { tail -20 "$WORK/jemalloc.log" >&2; exit 1; }
    ( cd "$WORK" && tar -xzf "$evdir.tar.gz" && cd "$evdir" &&
      ./configure --prefix="$WORK/deps" --disable-shared --disable-openssl --disable-samples > "$WORK/libevent.log" 2>&1 &&
      make -j"$jobs" >> "$WORK/libevent.log" 2>&1 && make install >> "$WORK/libevent.log" 2>&1 ) ||
        { tail -20 "$WORK/libevent.log" >&2; exit 1; }
    ( cd "$WORK" && tar -xzf "tmux-$tag.tar.gz" && cd "tmux-$tag" &&
      PKG_CONFIG_PATH="$WORK/deps/lib/pkgconfig" CPPFLAGS="-I$WORK/deps/include" LDFLAGS="-L$WORK/deps/lib" \
      JEMALLOC_CFLAGS="-I$WORK/deps/include" JEMALLOC_LIBS="-L$HOME/.local/lib -ljemalloc" \
      ./configure --prefix="$HOME/.local" --enable-utf8proc --enable-jemalloc > "$WORK/tmux.log" 2>&1 &&
      make -j"$jobs" >> "$WORK/tmux.log" 2>&1 && make install >> "$WORK/tmux.log" 2>&1 ) ||
        { tail -20 "$WORK/tmux.log" >&2; exit 1; }
    mark tmux "$tag"
}

install_nvm() {
    local tag; tag=$(latest_tag nvm-sh/nvm)
    up_to_date nvm "$tag" && return 0
    [[ -d $HOME/.nvm/.git ]] || git clone -q https://github.com/nvm-sh/nvm.git "$HOME/.nvm"
    git -C "$HOME/.nvm" fetch -q --tags origin
    git -C "$HOME/.nvm" -c advice.detachedHead=false checkout -q "$tag"
    mark nvm "$tag"
}

install_font() {
    local tag; tag=$(latest_tag ryanoasis/nerd-fonts)
    up_to_date nerd-font "$tag" && return 0
    dl ryanoasis/nerd-fonts "$tag" JetBrainsMono.zip
    mkdir -p "$HOME/Library/Fonts"
    # Only the regular family; the zip also carries Mono and Propo variants.
    unzip -q -o "$WORK/JetBrainsMono.zip" 'JetBrainsMonoNerdFont-*.ttf' -d "$HOME/Library/Fonts"
    mark nerd-font "$tag"
}

install_vscode() {
    local app="/Applications/Visual Studio Code.app"
    if [[ -d $app ]]; then
        echo "  VS Code already installed (it updates itself)"
    else
        echo "  downloading VS Code (Intel build)..."
        curl -fsSL --retry 2 -o "$WORK/vscode.zip" "https://update.code.visualstudio.com/latest/darwin/stable"
        ditto -x -k "$WORK/vscode.zip" /Applications
        echo "  VS Code installed"
    fi
    # .gitconfig uses `code --wait` as editor, merge and diff tool.
    ln -sf "$app/Contents/Resources/app/bin/code" "$BIN/code"
}

echo "Installing tools into $BIN"
gh_tool gh       cli/cli            'gh_{v}_macOS_amd64.zip'                'gh_{v}_checksums.txt'  gh
gh_tool git-lfs  git-lfs/git-lfs    'git-lfs-darwin-amd64-v{v}.zip'         sha256sums.asc          git-lfs
gh_tool starship starship/starship  'starship-x86_64-apple-darwin.tar.gz'   sidecar                 starship
gh_tool zoxide   ajeetdsouza/zoxide 'zoxide-{v}-x86_64-apple-darwin.tar.gz' none                    zoxide
gh_tool fzf      junegunn/fzf       'fzf-{v}-darwin_amd64.tar.gz'           'fzf_{v}_checksums.txt' fzf
gh_tool lsd      lsd-rs/lsd         'lsd-v{v}-x86_64-apple-darwin.tar.gz'   none                    lsd
gh_tool uv       astral-sh/uv       'uv-x86_64-apple-darwin.tar.gz'         sidecar                 uv uvx
install_nvm
install_font
install_vscode
install_tmux
echo "Done."
