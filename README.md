# Personal Agent Skills

A Git-versioned collection of personal agent skills following the open **Agent Skills (`SKILL.md`)** standard.

Skills are linked directly (via a folder junction on Windows / directory symlink on macOS & Linux) into:

- **`~/.agents/skills`** — discovered by **Codex**, **VS Code** (GitHub Copilot / Agent Chat), **OpenCode**, **Pi**, and standalone **Antigravity**
- **`~/.gemini/config/skills`** — required for **Antigravity in T3 Code** (T3 Code runs Antigravity with an isolated `GEMINI_HOME` and only bridges `~/.gemini/config/skills`, not `~/.agents/skills`), as well as Antigravity App, IDE, and CLI
- **`~/.claude/skills`** *(optional, via `-IncludeClaude` / `--include-claude`)* — discovered by **Claude Code** in T3 Code or CLI

## Repository Layout

```text
.
├── install.ps1                          # Windows installer (Directory Junctions, no admin needed)
├── install.sh                           # macOS / Linux installer (symlinks)
├── templates/
│   └── skill-template/
│       └── SKILL.md                     # Copy-paste boilerplate for new skills
└── skills/
    └── author-personal-skill/
        └── SKILL.md                     # Starter skill for authoring new skills
```

## Setup on a Machine

Clone this repository anywhere you like—both install scripts resolve paths relative to their own location.

### Windows (PowerShell)

```powershell
.\install.ps1
```

### macOS / Linux (Bash)

```bash
./install.sh
```

## Options

| Goal | Windows (`install.ps1`) | macOS / Linux (`install.sh`) |
| :--- | :--- | :--- |
| Default: link each target `skills/` folder directly *(new skills appear immediately after `git pull` without re-running)* | `.\install.ps1` | `./install.sh` |
| Link each skill folder individually *(coexists with third-party skills like `npx skills add ... -g`)* | `.\install.ps1 -Mode per-skill` | `./install.sh --mode per-skill` |
| Also link into `~/.claude/skills` *(for Claude Code in T3 Code or CLI)* | `.\install.ps1 -IncludeClaude` | `./install.sh --include-claude` |
| Preview changes without touching disk | `.\install.ps1 -DryRun` | `./install.sh --dry-run` |
| Remove links pointing to this repo | `.\install.ps1 -Uninstall` | `./install.sh --uninstall` |

> **T3 Code note:** After running the installer, open a new thread or run **Restart agent session** from the command palette. In the composer, skills are accessible via `$` (and via `/` unless **Settings → Chat → Show skills in slash menu** is disabled).

## Adding a New Skill

1. Copy `templates/skill-template` into `skills/<your-skill-name>/`.
2. Edit `skills/<your-skill-name>/SKILL.md` so `name` matches `<your-skill-name>` (lowercase + hyphens) and `description` clearly states when to activate it.
3. In the default `directory` mode, the new skill is picked up automatically (if using `per-skill` mode, re-run `.\install.ps1 -Mode per-skill` or `./install.sh --mode per-skill`).
4. Commit and push; on other machines, run `git pull` (and re-run the install script only if using `per-skill` mode).
