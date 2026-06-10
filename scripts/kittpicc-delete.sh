#!/usr/bin/env bash
# Deletes a session immediately. Refuses to delete active sessions.
# Usage: kittpicc-delete.sh <session-name> <session-dir>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

session="$1"
SESSION_DIR="$2"

win_id=$(xdotool search --name "^kitty-session-$session$" 2>/dev/null | head -n1)
if [ -n "$win_id" ]; then
    echo "change-header(cannot delete active session: $session"$'\n'"close it first, then delete)"
    exit 0
fi

rm -f "$SESSION_DIR/$session.kitty-session"
"$SCRIPTS_DIR/kittpicc-config.sh" delete "$session" 2>/dev/null
echo "reload($SCRIPTS_DIR/kittpicc-list.sh)"
