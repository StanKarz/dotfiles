# Project template for Claude Code

Starter `.claude/` setup for Python data science and ML projects. Global preferences
(uv, ruff, writing style and so on) live in `~/.claude/CLAUDE.md`, so this only holds
what a single project needs.

## Use it

```bash
cp -R ~/dotfiles/templates/project/{CLAUDE.md,.claude} /path/to/new-project/
cat ~/dotfiles/templates/project/.gitignore >> /path/to/new-project/.gitignore
```

Then fill in the `{{placeholders}}` in `CLAUDE.md`, delete the sections that don't apply,
and run `/init-project` so mission control can track it.

## What's included

| File | Purpose |
|------|---------|
| `CLAUDE.md` | Project instructions: commands, architecture, data, domain, gotchas |
| `.claude/settings.json` | Project permissions: uv, ruff, ty, read-only git; blocks pip, curl and secrets |
| `.claude/rules/code-style.md` | Python style, loaded for `.py` files |
| `.claude/rules/sql-conventions.md` | SQL style, loaded for `.sql` files and `src/data/` |
| `.claude/commands/explore.md` | `/explore <topic>`: scaffold a Marimo exploration notebook |
| `.claude/commands/profile.md` | `/profile <file>`: shapes, nulls, ranges and leakage risks for a dataset |
| `.gitignore` | Keeps `CLAUDE.local.md` and `.claude/settings.local.json` out of git |

For code review use the built-in `/code-review`; the old `/review` command was dropped.
