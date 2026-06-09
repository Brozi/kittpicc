#!/usr/bin/env bash
# Handles session deletion with a two-step confirmation.
# First ctrl-d: prompts for confirmation in the header.
# Second ctrl-d on the same session: deletes the file and reloads the list.
# Usage: kittpicc-delete.sh <session-name> <session-dir> <confirm-file>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

session="$1"
SESSION_DIR="$2"
CONFIRM_FILE="$3"

NORMAL_HEADER="↵ launch · C-p config preview"$'\n'"C-n new · C-b build · C-r rename"$'\n'"C-d delete · C-/ preview · esc close"

win_id=$(xdotool search --name "kitty-session-$session" 2>/dev/null | head -n1)
if [ -n "$win_id" ]; then
    echo "change-header(cannot delete active session: $session"$'\n'"close it first, then delete)"
    exit 0
fi

confirmed=$(cat "$CONFIRM_FILE" 2>/dev/null)

if [ "$confirmed" = "$session" ]; then
    rm -f "$SESSION_DIR/$session.kitty-session"
    "$SCRIPTS_DIR/kittpicc-config.sh" delete "$session" 2>/dev/null
    echo "" > "$CONFIRM_FILE"
    echo "reload($SCRIPTS_DIR/kittpicc-list.sh)+change-header($NORMAL_HEADER)"
else
    echo "$session" > "$CONFIRM_FILE"
    echo "change-header(confirm with C-d to delete"$'\n'"any other key to cancel)"
fi
