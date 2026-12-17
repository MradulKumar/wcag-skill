#!/usr/bin/env bash
# Install a WCAG skill into a project (Claude Code + GitHub Copilot) or globally for Claude.
#   ./install.sh <skill> /path/to/project   # project-level: .claude/skills + .github/skills (+ Copilot prompt if present)
#   ./install.sh <skill> --global           # ~/.claude/skills (Claude Code, all projects)
#   ./install.sh --list                     # available skills
# <skill>: ios-wcag | android-wcag | web-wcag | react-native-wcag
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"

if [ "${1:-}" = "--list" ]; then ls "$ROOT/skills"; exit 0; fi
[ $# -eq 2 ] || { echo "usage: $0 <skill> <project-dir>|--global   (or --list)" >&2; exit 1; }

NAME="$1"; TARGET="$2"
SRC="$ROOT/skills/$NAME"
[ -f "$SRC/SKILL.md" ] || { echo "unknown skill '$NAME' (try --list)" >&2; exit 1; }

copy() { mkdir -p "$1" && rm -rf "$1/$NAME" && cp -R "$SRC" "$1/$NAME" && echo "installed -> $1/$NAME"; }

if [ "$TARGET" = "--global" ]; then
  copy "$HOME/.claude/skills"
else
  [ -d "$TARGET" ] || { echo "not a directory: $TARGET" >&2; exit 1; }
  copy "$TARGET/.claude/skills"   # Claude Code
  copy "$TARGET/.github/skills"   # GitHub Copilot agent skills (VS Code, CLI, coding agent)
  PROMPT="$ROOT/.github/prompts/$NAME.prompt.md"
  if [ -f "$PROMPT" ]; then
    mkdir -p "$TARGET/.github/prompts" && cp "$PROMPT" "$TARGET/.github/prompts/$NAME.prompt.md"
    echo "installed -> $TARGET/.github/prompts/$NAME.prompt.md (Copilot Chat: /$NAME)"
  fi
fi
