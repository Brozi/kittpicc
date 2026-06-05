#!/usr/bin/env bash
# Outputs the fzf action to execute when enter is pressed.
# In preview mode: accept the selection (launches/focuses the session).
# In config mode:  open the session config file in nvim in a new kitty window.
# Usage: kittpicc-enter.sh <mode-file> <session-dir>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE_FILE="$1"
SESSION_DIR="$2"

mode=$(cat "$MODE_FILE" 2>/dev/null)

if [ "$mode" = create ]; then
    echo "execute($SCRIPTS_DIR/kittpicc-do-create.sh {q} '$SESSION_DIR')+abort"
elif [ "$mode" = build ]; then
    echo "execute($SCRIPTS_DIR/kittpicc-do-build.sh {q} '$SESSION_DIR')+abort"
elif [ "$mode" = config ]; then
    echo "execute(kitty --detach nvim $SESSION_DIR/{1}.kitty-session)+abort"
else
    echo "accept"
fi
