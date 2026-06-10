#!/usr/bin/env bash
# Toggles fzf into/out of "rename session" mode.
# Usage: kittpicc-rename-toggle.sh <mode-file> <target-file> <selected>

MODE_FILE="$1"
TARGET_FILE="$2"
SELECTED="$3"

if [ "$(cat "$MODE_FILE" 2>/dev/null)" = rename ]; then
    echo preview > "$MODE_FILE"
    printf 'change-prompt(⚡  )+change-header(↵ launch · C-p config preview\nC-n new · C-b build · C-r rename\nA-d delete · C-/ preview · esc close)+change-input-label( session filter )+clear-query'
else
    echo rename > "$MODE_FILE"
    echo "$SELECTED" > "$TARGET_FILE"
    printf 'change-prompt(rename:  )+change-header(type new name · ↵ rename · C-r cancel)+change-input-label( new session name )+clear-query'
fi
