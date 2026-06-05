#!/usr/bin/env bash
# Toggles fzf into/out of "create new session" mode.
# In create mode the query box doubles as a session name input.
# Usage: kittpicc-create-toggle.sh <mode-file>

MODE_FILE="$1"

if [ "$(cat "$MODE_FILE" 2>/dev/null)" = create ]; then
    echo preview > "$MODE_FILE"
    printf 'change-prompt(⚡  )+change-header(↵ launch · C-p config preview\nC-n new · C-b build · C-d delete\nC-/ preview · esc close)+change-input-label( session filter )+clear-query'
else
    echo create > "$MODE_FILE"
    echo "change-prompt(new session:  )+change-header( type name · ↵ create · C-n cancel)+change-input-label( enter new session name )+clear-query"
fi
