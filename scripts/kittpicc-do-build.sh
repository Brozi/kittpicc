#!/usr/bin/env bash
# Launches a fresh kitty window with F1 pre-mapped to save the layout as a
# named session file. User sets up splits/tabs/programs, then presses F1.
# Usage: kittpicc-do-build.sh <name> <session-dir>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

display_name="$1"
SESSION_DIR="$2"

name=$(printf '%s' "$display_name" | tr ' ' '-' | tr -cd '[:alnum:]-_')
[ -z "$name" ] && exit 1

session_file="$SESSION_DIR/$name.kitty-session"
[ -f "$session_file" ] && exit 1

"$SCRIPTS_DIR/kittpicc-config.sh" add "$name" "$display_name" "" "" 2>/dev/null

(
    # Poll every 2 s for up to 1 h. Each time the session file is written (F1
    # pressed), strip absolute vim paths and injected --title flags, then run
    # detect to sync cwd/program/args into kittpicc.toml. Loop exits early if
    # the build window is closed before the hour is up.
    last_mtime=""
    i=0
    while [ $((i++)) -lt 1800 ]; do
        sleep 2
        xdotool search --name "^kitty-build-$name$" 2>/dev/null | grep -q . || break
        [ -f "$session_file" ] && [ -s "$session_file" ] || continue
        current_mtime=$(stat -c %Y "$session_file" 2>/dev/null)
        [ "$current_mtime" = "$last_mtime" ] && continue
        last_mtime="$current_mtime"
        sed -i -E "s|/[^' \"]+/(n?e?o?vim)\b|\1|g" "$session_file"
        sed -i "s/ '--title=[^']*'//g" "$session_file"
        "$SCRIPTS_DIR/kittpicc-config.sh" detect "$name" "$session_file"
    done
) &

kitty --detach --title "kitty-build-$name" \
    -o "map f1 save_as_session --use-foreground-process $session_file"
