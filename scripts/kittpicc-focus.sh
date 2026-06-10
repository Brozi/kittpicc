#!/usr/bin/env bash
# Updates the header on cursor focus change.
# Shows "goto" for active sessions, "launch" for inactive ones.
# Usage: kittpicc-focus.sh <session-name>

session="$1"

win_id=$(xdotool search --name "^kitty-session-$session$" 2>/dev/null | head -n1)
if [ -n "$win_id" ]; then
    action="↵ goto"
else
    action="↵ launch"
fi

printf "change-header($action · C-p config preview\nC-n new · C-b build · C-r rename\nA-d delete · C-/ preview · esc close)"
