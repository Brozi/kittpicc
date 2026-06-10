#!/usr/bin/env bash
# Toggles fzf into/out of "build session" mode.
# In build mode the query box accepts a session name; Enter launches a fresh
# kitty window with F1 pre-mapped to save the layout to the sessions folder.
# Usage: kittpicc-build-toggle.sh <mode-file>

MODE_FILE="$1"

if [ "$(cat "$MODE_FILE" 2>/dev/null)" = build ]; then
    echo preview > "$MODE_FILE"
    printf 'change-prompt(⚡  )+change-header(↵ launch · C-p config preview\nC-n new · C-b build · C-r rename\nA-d delete · C-/ preview · esc close)+change-input-label( session filter )+clear-query'
else
    echo build > "$MODE_FILE"
    printf 'change-prompt(build session:  )+change-header(type a name · ↵ open builder · C-b cancel\nset up layout in new window · F1 to save)+change-input-label( new session name )+clear-query'
fi
