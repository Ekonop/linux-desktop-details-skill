#!/usr/bin/env bash
# Install the linux-desktop-essentials skill into agent skill directories.
# Idempotent: re-running updates the installed copy in place.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_NAME="linux-desktop-essentials"

usage() {
    cat <<'EOF'
Usage: ./install.sh [--all|--claude|--codex|--muse|--dest DIR]...

  (no flags)   auto-detect: install wherever an agent skill dir exists
               (~/.claude/skills, ~/.codex/skills,
               ~/workspace/custom-skills); if none exist, use ~/.claude/skills
  --all        install to all three locations above
  --claude     ~/.claude/skills/linux-desktop-essentials
  --codex      ~/.codex/skills/linux-desktop-essentials
  --muse       ~/workspace/custom-skills/linux_desktop_essentials
  --dest DIR   DIR/linux-desktop-essentials (any other harness)
EOF
}

install_to() {
    local dest="$1"
    mkdir -p "$dest/scripts" "$dest/templates"
    cp "$SRC/skills/$SKILL_NAME/SKILL.md" "$dest/SKILL.md"
    cp "$SRC/skills/$SKILL_NAME/scripts/check-desktop-integration.sh" "$dest/scripts/"
    cp "$SRC/skills/$SKILL_NAME/templates/example.desktop" "$dest/templates/"
    chmod +x "$dest/scripts/check-desktop-integration.sh"
    echo "installed: $dest/SKILL.md"
}

targets=()
while [ $# -gt 0 ]; do
    case "$1" in
        --all)
            targets+=("$HOME/.claude/skills/$SKILL_NAME"
                      "$HOME/.codex/skills/$SKILL_NAME"
                      "$HOME/workspace/custom-skills/linux_desktop_essentials")
            ;;
        --claude) targets+=("$HOME/.claude/skills/$SKILL_NAME") ;;
        --codex)  targets+=("$HOME/.codex/skills/$SKILL_NAME") ;;
        --muse)   targets+=("$HOME/workspace/custom-skills/linux_desktop_essentials") ;;
        --dest)
            [ $# -ge 2 ] || { echo "--dest needs a directory" >&2; exit 2; }
            targets+=("$2/$SKILL_NAME"); shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

if [ ${#targets[@]} -eq 0 ]; then
    [ -d "$HOME/.claude" ] && targets+=("$HOME/.claude/skills/$SKILL_NAME")
    [ -d "$HOME/.codex" ] && targets+=("$HOME/.codex/skills/$SKILL_NAME")
    [ -d "$HOME/workspace/custom-skills" ] && \
        targets+=("$HOME/workspace/custom-skills/linux_desktop_essentials")
    [ ${#targets[@]} -eq 0 ] && targets+=("$HOME/.claude/skills/$SKILL_NAME")
fi

for t in "${targets[@]}"; do install_to "$t"; done
