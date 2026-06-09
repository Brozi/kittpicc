#!/usr/bin/env bash
# Resets confirmation state and updates the header on cursor focus change.
# Shows "goto" for active sessions, "launch" for inactive ones.
# Usage: kittpicc-focus.sh <session-name> <confirm-file>

session="$1"
CONFIRM_FILE="$2"
echo > "$CONFIRM_FILE"

win_id=$(xdotool search --name "kitty-session-$session" 2>/dev/null | head -n1)
if [ -n "$win_id" ]; then
    action="↵ goto"
else
    action="↵ launch"
fi

printf "change-header($action · C-p config preview\nC-n new · C-b build · C-r rename\nC-d delete · C-/ preview · esc close)"
