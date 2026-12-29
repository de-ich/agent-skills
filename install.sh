#!/usr/bin/env bash
set -euo pipefail

MODE="directory"
INCLUDE_CLAUDE=false
UNINSTALL=false
DRY_RUN=false

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Links personal agent skills from this repository into user-level skill directories:
  - ~/.agents/skills         (Codex, VS Code / Copilot, OpenCode, Pi, standalone Antigravity)
  - ~/.gemini/config/skills  (Antigravity in T3 Code, Antigravity App, IDE, and CLI)
  - ~/.claude/skills         (Claude Code, with --include-claude)

Paths are resolved relative to this script, so the repo can live anywhere.

Options:
  --mode <directory|per-skill>  Linking mode (default: directory)
                                directory: symlink each target skills/ dir -> <repo>/skills
                                per-skill: one symlink per skill inside each target skills/<name>
  --include-claude              Also link into ~/.claude/skills (for Claude Code)
  --uninstall                   Remove symlinks pointing into this repository
  --dry-run                     Preview changes without modifying the filesystem
  -h, --help                    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      [[ $# -ge 2 ]] || { echo "Error: --mode requires a value" >&2; exit 1; }
      MODE="$2"
      shift 2
      ;;
    --include-claude)
      INCLUDE_CLAUDE=true
      shift
      ;;
    --uninstall)
      UNINSTALL=true
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" != "per-skill" && "$MODE" != "directory" ]]; then
  echo "Error: --mode must be 'per-skill' or 'directory' (got '$MODE')" >&2
  exit 1
fi

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SKILLS_SOURCE="$REPO_ROOT/skills"

if [[ ! -d "$SKILLS_SOURCE" ]]; then
  echo "Error: Skills source directory not found: $SKILLS_SOURCE" >&2
  exit 1
fi

TARGET_ROOTS=(
  "$HOME/.agents/skills"
  "$HOME/.gemini/config/skills"
)
if [[ "$INCLUDE_CLAUDE" == "true" ]]; then
  TARGET_ROOTS+=("$HOME/.claude/skills")
fi

# Collect valid skill directories (containing SKILL.md)
SKILL_DIRS=()
while IFS= read -r dir; do
  [[ -n "$dir" ]] && SKILL_DIRS+=("$dir")
done < <(find "$SKILLS_SOURCE" -mindepth 1 -maxdepth 1 -type d | sort)

VALID_SKILLS=()
for dir in "${SKILL_DIRS[@]}"; do
  if [[ -f "$dir/SKILL.md" ]]; then
    VALID_SKILLS+=("$dir")
  fi
done

ensure_symlink() {
  local link_path="$1"
  local target_path="$2"

  if [[ -L "$link_path" ]]; then
    local existing_target
    existing_target="$(readlink "$link_path")"
    if [[ "$existing_target" == "$target_path" ]]; then
      echo "  [ok]      $link_path -> $target_path"
      return
    fi
    echo "  [update]  $link_path -> $target_path (was: $existing_target)"
    if [[ "$DRY_RUN" == "false" ]]; then
      rm "$link_path"
      ln -s "$target_path" "$link_path"
    fi
    return
  fi

  if [[ -e "$link_path" ]]; then
    echo "  [warn]    Skipping '$link_path': a real directory or file already exists there." >&2
    return
  fi

  echo "  [link]    $link_path -> $target_path"
  if [[ "$DRY_RUN" == "false" ]]; then
    mkdir -p "$(dirname -- "$link_path")"
    ln -s "$target_path" "$link_path"
  fi
}

remove_symlink_safe() {
  local link_path="$1"
  if [[ ! -L "$link_path" ]]; then
    echo "Error: Refusing to remove non-symlink: $link_path" >&2
    exit 1
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    echo "  [dry-run] remove symlink $link_path"
  else
    rm "$link_path"
  fi
}

echo "Repository : $REPO_ROOT"
echo "Skills dir : $SKILLS_SOURCE (${#VALID_SKILLS[@]} skill(s) found)"
if [[ "$UNINSTALL" == "true" ]]; then
  echo "Action     : uninstall"
else
  echo "Action     : install ($MODE mode)"
fi
if [[ "$DRY_RUN" == "true" ]]; then
  echo "Dry run    : enabled (no changes will be made)"
fi
echo ""

for target_root in "${TARGET_ROOTS[@]}"; do
  echo "Target: $target_root"

  if [[ "$UNINSTALL" == "true" ]]; then
    if [[ -L "$target_root" ]]; then
      dest="$(readlink "$target_root")"
      if [[ "$dest" == "$SKILLS_SOURCE" ]]; then
        echo "  [remove]  $target_root"
        remove_symlink_safe "$target_root"
      else
        echo "  [skip]    points elsewhere ($dest)"
      fi
      continue
    fi

    if [[ ! -d "$target_root" ]]; then
      echo "  [skip]    not present"
      continue
    fi

    removed_any=false
    shopt -s nullglob dotglob
    for entry in "$target_root"/*; do
      if [[ -L "$entry" ]]; then
        dest="$(readlink "$entry")"
        if [[ "$dest" == "$SKILLS_SOURCE/"* ]]; then
          echo "  [remove]  $entry"
          remove_symlink_safe "$entry"
          removed_any=true
        fi
      fi
    done
    shopt -u nullglob dotglob

    if [[ "$removed_any" == "false" ]]; then
      echo "  [skip]    no links pointing into this repo"
    fi
    continue
  fi

  if [[ "$MODE" == "directory" ]]; then
    if [[ -d "$target_root" && ! -L "$target_root" ]]; then
      only_managed_links=true
      entries=()
      shopt -s nullglob dotglob
      for entry in "$target_root"/*; do
        entries+=("$entry")
        if [[ ! -L "$entry" ]]; then
          only_managed_links=false
          break
        fi
        dest="$(readlink "$entry")"
        if [[ "$dest" != "$SKILLS_SOURCE/"* ]]; then
          only_managed_links=false
          break
        fi
      done
      shopt -u nullglob dotglob

      if [[ "$only_managed_links" == "true" ]]; then
        if [[ "${#entries[@]}" -gt 0 ]]; then
          echo "  [switch]  replacing per-skill symlinks in $target_root with a directory symlink"
          for entry in "${entries[@]}"; do
            remove_symlink_safe "$entry"
          done
        else
          echo "  [replace] replacing empty directory $target_root with a directory symlink"
        fi

        if [[ "$DRY_RUN" == "true" ]]; then
          echo "  [dry-run] rmdir $target_root"
          echo "  [link]    $target_root -> $SKILLS_SOURCE"
          continue
        fi
        rmdir "$target_root"
      else
        echo "  [warn]    Skipping '$target_root': a real directory with unmanaged files already exists there. Move or remove it manually, or use '--mode per-skill'." >&2
        continue
      fi
    fi

    ensure_symlink "$target_root" "$SKILLS_SOURCE"
    continue
  fi

  # per-skill mode
  if [[ -L "$target_root" ]]; then
    existing_root_target="$(readlink "$target_root")"
    if [[ "$existing_root_target" == "$SKILLS_SOURCE" ]]; then
      echo "  [switch]  replacing directory symlink at $target_root with per-skill symlinks"
      remove_symlink_safe "$target_root"
    else
      echo "  [warn]    Skipping '$target_root': it is a symlink pointing elsewhere ($existing_root_target)." >&2
      continue
    fi
  fi

  if [[ ! -d "$target_root" ]]; then
    if [[ "$DRY_RUN" == "true" ]]; then
      echo "  [dry-run] mkdir -p $target_root"
    else
      mkdir -p "$target_root"
    fi
  fi

  for skill_dir in "${VALID_SKILLS[@]}"; do
    skill_name="$(basename -- "$skill_dir")"
    ensure_symlink "$target_root/$skill_name" "$skill_dir"
  done

  # Prune stale symlinks inside target_root that point into this repo's skills dir
  if [[ -d "$target_root" ]]; then
    shopt -s nullglob dotglob
    for entry in "$target_root"/*; do
      if [[ -L "$entry" ]]; then
        dest="$(readlink "$entry")"
        if [[ "$dest" == "$SKILLS_SOURCE/"* ]]; then
          if [[ ! -d "$dest" || ! -f "$dest/SKILL.md" ]]; then
            echo "  [prune]   $entry (removed from repo)"
            remove_symlink_safe "$entry"
          fi
        fi
      fi
    done
    shopt -u nullglob dotglob
  fi
done

echo ""
echo "Done."
