#!/usr/bin/env bash
# Outputs the fzf action to execute when enter is pressed.
# In preview mode: accept the selection (launches/focuses the session).
# In config mode:  open the session config file in nvim in a new kitty window.
# In rename mode:  rename the session and reload the picker.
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
    # FZF_QUERY holds the new name the user typed. {1} can't be used here because
    # typing in rename mode filters the list to nothing, making {1} empty.
    new_name="$FZF_QUERY"
    # RENAME_TARGET_FILE holds the session key saved at C-r time (before the query changed).
    session=$(cat "$RENAME_TARGET_FILE" 2>/dev/null)
    if [ -n "$new_name" ] && [ -n "$session" ]; then
        "$SCRIPTS_DIR/kittpicc-config.sh" rename "$session" "$new_name"
        # Search by file key (col 1, before the tab) — the display name just changed
        # so searching by name would miss it, but the file key is stable.
        pos=$("$SCRIPTS_DIR/kittpicc-list.sh" | grep -n "^${session}"$'\t' | cut -d: -f1)
        echo "${pos:-}" > "$POS_FILE"
    fi
    echo "reload($SCRIPTS_DIR/kittpicc-list.sh)+clear-query+change-prompt(⚡  )+change-input-label( session filter )"
else
    echo "accept"
fi
