#!/usr/bin/env bash
# Outputs the fzf action to execute when enter is pressed.
# In preview mode: accept the selection (launches/focuses the session).
# In config mode:  open the session config file in nvim in a new kitty window.
# Usage: kittpicc-enter.sh <mode-file> <session-dir> <rename-target-file> <pos-file>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE_FILE="$1"
SESSION_DIR="$2"
RENAME_TARGET_FILE="$3"
POS_FILE="$4"

mode=$(cat "$MODE_FILE" 2>/dev/null)

if [ "$mode" = build ]; then
    echo "execute($SCRIPTS_DIR/kittpicc-do-build.sh {q} '$SESSION_DIR')+abort"
elif [ "$mode" = config ]; then
    echo "execute(kitty --detach nvim $SESSION_DIR/{1}.kitty-session)+abort"
elif [ "$mode" = rename ]; then
    echo preview > "$MODE_FILE"
    new_name="$FZF_QUERY"
    session=$(cat "$RENAME_TARGET_FILE" 2>/dev/null)
    if [ -n "$new_name" ] && [ -n "$session" ]; then
        "$SCRIPTS_DIR/kittpicc-config.sh" rename "$session" "$new_name"
        pos=$("$SCRIPTS_DIR/kittpicc-list.sh" | grep -n "^${session}"$'\t' | cut -d: -f1)
        echo "${pos:-}" > "$POS_FILE"
    fi
    echo "reload($SCRIPTS_DIR/kittpicc-list.sh)+clear-query+change-prompt(⚡  )+change-input-label( session filter )"
else
    echo "accept"
fi
