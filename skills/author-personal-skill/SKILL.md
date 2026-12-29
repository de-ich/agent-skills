---
name: author-personal-skill
description: >-
  Create or refine a personal agent skill in the user's cross-tool skills repository.
  Use when the user asks to add a new skill, turn a workflow into a reusable skill,
  or validate a SKILL.md for compatibility across T3 Code, VS Code, and Antigravity.
---

# Author a Personal Agent Skill

Follow the open Agent Skills (`SKILL.md`) specification so the skill works cleanly
across T3 Code providers (Antigravity, Codex, Claude Code, Copilot), VS Code,
and local Antigravity installations.

## 1. Choose Location and Folder Name

- Place each skill in `<repo>/skills/<skill-name>/SKILL.md`.
- Name the directory using lowercase letters, digits, and hyphens only (max 64 chars),
  matching the `name` field in frontmatter exactly.

```text
skills/<skill-name>/
├── SKILL.md        # Required
├── scripts/        # Optional: cross-platform helper scripts (prefer Python/Node or both .ps1/.sh)
└── references/     # Optional: detailed docs linked from SKILL.md on demand
```

## 2. Write Strict Frontmatter

Keep YAML frontmatter minimal and strict so even strict parsers (e.g., Codex) load it:

```markdown
---
name: my-skill-name
description: >-
  Concise summary of what the skill does. Use when the user asks to <specific trigger>.
---
```

- `name` (required): must match the parent folder name.
- `description` (required): write in third person and state both **what** it does and **when** to trigger it.

## 3. Keep Instructions Concise (Progressive Disclosure)

- Do not repeat general programming advice the model already knows.
- Put only your personal conventions, concrete steps, commands, and verification checks in `SKILL.md`.
- Move long reference tables or examples into `./references/` and link them with relative Markdown links.
- Avoid hardcoding machine-specific absolute paths.

## 4. Install / Verify

- If the repo is linked in `per-skill` mode, re-run the repo's install script (`.\install.ps1` on Windows or `./install.sh` on macOS/Linux) so the new skill folder is linked into `~/.agents/skills/`.
- If linked in `directory` mode, the new skill is discovered immediately with no re-run needed.
