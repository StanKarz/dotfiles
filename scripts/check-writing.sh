#!/bin/bash
# check-writing.sh — flag stock AI phrases and American spellings in prose.
#
#   ~/dotfiles/scripts/check-writing.sh draft.md [more.md ...]
#
# Prints each hit with its line number. Exits 0 when clean, 1 on a hit and 2
# when a file is missing, so mission control can use it as a `cmd` check.
# The rules themselves live in the global CLAUDE.md; this covers only the words
# a pattern can catch, and leaves out ones with honest uses (robust, landscape).
set -uo pipefail

[[ $# -gt 0 ]] || { echo "usage: check-writing.sh FILE..." >&2; exit 2; }

stock='delv(e|ing)|tapestr|game.changer|crucial|leverag|ever-evolving|testament to|underscor|seamless|streamlin|utili[sz]|(serves|stands) as a|the kicker|in conclusion|to sum up|worth noting'
american='organiz|optimiz|realiz|recogniz|analyz|summariz|prioritiz|emphasiz|behavior|color|favor|defense|modeling'

status=0
for f in "$@"; do
    [[ -f "$f" ]] || { echo "not found: $f" >&2; exit 2; }
    if grep -nHiE "$stock|$american" "$f"; then status=1; fi
done
exit $status
