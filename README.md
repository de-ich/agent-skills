# Personal Agent Skills

A Git-versioned collection of personal agent skills following the open **Agent Skills (`SKILL.md`)** standard.

Skills are linked into **`~/.agents/skills`**, which is natively discovered by:

- **T3 Code** (Antigravity, Codex, GitHub Copilot, OpenCode, Pi)
- **VS Code** (GitHub Copilot / Agent Chat)
- **Antigravity** (App, IDE, CLI)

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
| Default: link each skill folder individually *(coexists with third-party skills like `npx skills`)* | `.\install.ps1` | `./install.sh` |
| Link the entire `skills/` folder directly *(new skills appear immediately after `git pull` without re-running)* | `.\install.ps1 -Mode directory` | `./install.sh --mode directory` |
| Also link into `~/.claude/skills` *(for Claude Code in T3 Code or CLI)* | `.\install.ps1 -IncludeClaude` | `./install.sh --include-claude` |
| Preview changes without touching disk | `.\install.ps1 -DryRun` | `./install.sh --dry-run` |
| Remove links pointing to this repo | `.\install.ps1 -Uninstall` | `./install.sh --uninstall` |

## Adding a New Skill

1. Copy `templates/skill-template` into `skills/<your-skill-name>/`.
2. Edit `skills/<your-skill-name>/SKILL.md` so `name` matches `<your-skill-name>` (lowercase + hyphens) and `description` clearly states when to activate it.
3. If using default `per-skill` mode, re-run `.\install.ps1` (or `./install.sh`) to link the new folder. Edits to existing skills take effect immediately.
4. Commit and push; on other machines, run `git pull` (and re-run the install script if you added/removed a skill in `per-skill` mode).
