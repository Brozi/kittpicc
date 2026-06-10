#!/usr/bin/env bash
# Toggles the fzf preview between session file content and kitty session config.
# Usage: kittpicc-preview-toggle.sh <mode-file> <session-dir>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE_FILE="$1"
SESSION_DIR="$2"

if [ "$(cat "$MODE_FILE" 2>/dev/null)" = config ]; then
    echo preview > "$MODE_FILE"
    actions="change-preview($SCRIPTS_DIR/kittpicc-preview.sh {1})"
    actions+="+change-preview-label( session preview )"
    actions+="+change-header(↵ launch · C-p config preview"$'\n'"C-n new · C-b build · C-r rename"$'\n'"A-d delete · C-/ preview · esc close)"
    actions+="+change-input-label( session filter )"
    actions+="+change-prompt(⚡  )"
else
    echo config > "$MODE_FILE"
    actions="change-preview(bat --style=snip --color=always --language=bash $SESSION_DIR/{1}.kitty-session)"
    actions+="+change-preview-label( kitty session config preview )"
    actions+="+change-header(↵ edit config · C-p session preview"$'\n'"C-n new · C-b build · C-r rename"$'\n'"A-d delete · C-/ preview · esc close)"
    actions+="+change-input-label( session filter )"
    actions+="+change-prompt(⚡  )"
fi

echo "$actions"
