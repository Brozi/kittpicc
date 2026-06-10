#!/usr/bin/env bash
# kittpicc — launch or focus a kitty session chosen via an fzf picker.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

find_window() { xdotool search --name "^kitty-session-$1$" 2>/dev/null | head -n1; }

export LAUNCH_CWD="$PWD"

# Temp files survive for the lifetime of the picker (cleaned up by trap).
# MODE_FILE        — current fzf mode: preview | config | build | rename
# RENAME_TARGET_FILE — session key saved at C-r time, before the query changes and {1} goes empty
# POS_FILE         — position hint written after rename, consumed by the load event to focus the renamed item
MODE_FILE=$(mktemp /tmp/kittpicc-mode.XXXXXX)
echo preview > "$MODE_FILE"
RENAME_TARGET_FILE=$(mktemp /tmp/kittpicc-rename-target.XXXXXX)
POS_FILE=$(mktemp /tmp/kittpicc-pos.XXXXXX)
trap "rm -f '$MODE_FILE' '$RENAME_TARGET_FILE' '$POS_FILE'" EXIT INT TERM

selected=$("$SCRIPTS_DIR/kittpicc-list.sh" | \
    fzf --ansi --delimiter=$'\t' --with-nth=2 \
        --prompt='⚡  ' \
        --height=100% --border=none --no-sort --layout=reverse \
        --input-border=rounded --list-border=rounded --preview-border=rounded \
        --header="↵ launch · C-p config preview"$'\n'"C-n new · C-b build · C-r rename"$'\n'"A-d delete · C-/ preview · esc close" \
        --color=header:italic \
        --input-label=" session filter " \
        --preview-label=" session preview " \
        --preview "$SCRIPTS_DIR/kittpicc-preview.sh {1}" \
        --preview-window 'right:60%' \
        --bind "load:transform($SCRIPTS_DIR/kittpicc-select.sh '$POS_FILE')" \
        --bind 'resize:transform(echo "change-preview-window(right:$((FZF_COLUMNS-46)))")' \
        --bind 'ctrl-/:change-preview-window(down|hidden|)' \
        --bind "ctrl-p:transform($SCRIPTS_DIR/kittpicc-preview-toggle.sh '$MODE_FILE' '$SESSION_DIR')" \
        --bind "ctrl-n:become($SCRIPTS_DIR/kittpicc-new-from-cwd.sh)" \
        --bind "ctrl-b:transform($SCRIPTS_DIR/kittpicc-build-toggle.sh '$MODE_FILE')" \
        --bind "ctrl-r:transform($SCRIPTS_DIR/kittpicc-rename-toggle.sh '$MODE_FILE' '$RENAME_TARGET_FILE' {1})" \
        --bind "alt-d:transform($SCRIPTS_DIR/kittpicc-delete.sh {1} '$SESSION_DIR')" \
        --bind "focus:transform($SCRIPTS_DIR/kittpicc-focus.sh {1})" \
        --bind "enter:transform($SCRIPTS_DIR/kittpicc-enter.sh '$MODE_FILE' '$SESSION_DIR' '$RENAME_TARGET_FILE' '$POS_FILE')")
[ -z "$selected" ] && exit 0

session_name="${selected%%$'\t'*}"
session_file="$SESSION_DIR/$session_name.kitty-session"
win_id=$(find_window "$session_name")

if [ -n "$win_id" ]; then
    xdotool windowactivate --sync "$win_id"
else
    cwd=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$session_name" cwd)
    program=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$session_name" program)
    args=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$session_name" args)

    if [ -n "$program" ]; then
        tmp=$(mktemp)
        # Rewrite the session file from TOML values before launch so that
        # cwd and program/args reflect any edits made since the file was saved.
        awk -v cwd="$cwd" -v program="$program" -v args="$args" -v q="'" '
            /^cd / && cwd != "" { print "cd " cwd; next }
            !done && /^launch / {
                id = ""
                s = $0
                if (sub(/.*kitty-unserialize-data=\{"id": /, "", s)) {
                    match(s, /^[0-9]+/)
                    id = substr(s, 1, RLENGTH)
                }
                if (id != "") {
                    line = "launch " q "kitty-unserialize-data={\"id\": " id "}" q
                } else {
                    line = "launch"
                }
                line = line " " program
                if (args != "") line = line " " args
                print line
                done=1; next
            }
            { print }
        ' "$session_file" > "$tmp" && mv "$tmp" "$session_file"
    fi

    kitty --detach --title "kitty-session-$session_name" --session "$session_file"
fi
