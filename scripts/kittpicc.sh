#!/usr/bin/env bash
# kittpicc — launch or focus a kitty session chosen via an fzf picker.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

GLYPH_CIRCLE=$(printf '\xef\x84\x91')    # U+F111 nf-fa-circle
GLYPH_CIRCLE_O=$(printf '\xef\x84\x8c')  # U+F10C nf-fa-circle_o
ICON_ACTIVE=$'\033[32m'"${GLYPH_CIRCLE}"$'\033[0m'
ICON_INACTIVE=$'\033[2;37m'"${GLYPH_CIRCLE_O}"$'\033[0m'

find_window() { xdotool search --name "kitty-session-$1" 2>/dev/null | head -n1; }

# Load display names from kittpicc.toml
declare -A NAMES
while IFS=$'\t' read -r f n; do NAMES["$f"]="$n"; done \
    < <("$SCRIPTS_DIR/kittpicc-config.sh" list 2>/dev/null)

active_items=()
inactive_items=()

for f in "$SESSION_DIR"/*.kitty-session; do
    [ -f "$f" ] || continue
    session="${f##*/}"; session="${session%.kitty-session}"
    label="${NAMES[$session]:-$session}"
    if [ -n "$(find_window "$session")" ]; then
        active_items+=("${session}"$'\t'"${ICON_ACTIVE} ${label}")
    else
        inactive_items+=("${session}"$'\t'"${ICON_INACTIVE} ${label}")
    fi
done

items=("${active_items[@]}" "${inactive_items[@]}")

export LAUNCH_CWD="$PWD"

MODE_FILE=$(mktemp /tmp/kittpicc-mode.XXXXXX)
echo preview > "$MODE_FILE"
CONFIRM_FILE=$(mktemp /tmp/kittpicc-confirm.XXXXXX)
trap "rm -f '$MODE_FILE' '$CONFIRM_FILE'" EXIT INT TERM

selected=$(printf '%s\n' "${items[@]}" | \
    fzf --ansi --delimiter=$'\t' --with-nth=2 \
        --prompt='⚡  ' \
        --height=100% --border=none --no-sort --layout=reverse \
        --input-border=rounded --list-border=rounded --preview-border=rounded \
        --header="↵ launch · C-p config preview"$'\n'"C-n new · C-b build · C-d delete"$'\n'"C-/ preview · esc close" \
        --color=header:italic \
        --input-label=" session filter " \
        --preview-label=" session preview " \
        --preview "$SCRIPTS_DIR/kittpicc-preview.sh {1}" \
        --preview-window 'right:60%' \
        --bind 'load:transform(echo "change-preview-window(right:$((FZF_COLUMNS-46)))")' \
        --bind 'resize:transform(echo "change-preview-window(right:$((FZF_COLUMNS-46)))")' \
        --bind 'ctrl-/:change-preview-window(down|hidden|)' \
        --bind "ctrl-p:transform($SCRIPTS_DIR/kittpicc-preview-toggle.sh '$MODE_FILE' '$SESSION_DIR')" \
        --bind "ctrl-n:become($SCRIPTS_DIR/kittpicc-new-from-cwd.sh)" \
        --bind "ctrl-b:transform($SCRIPTS_DIR/kittpicc-build-toggle.sh '$MODE_FILE')" \
        --bind "ctrl-d:transform($SCRIPTS_DIR/kittpicc-delete.sh {1} '$SESSION_DIR' '$CONFIRM_FILE' '$SCRIPTS_DIR')" \
        --bind "focus:transform($SCRIPTS_DIR/kittpicc-focus.sh {1} '$CONFIRM_FILE')" \
        --bind "enter:transform($SCRIPTS_DIR/kittpicc-enter.sh '$MODE_FILE' '$SESSION_DIR')")
[ -z "$selected" ] && exit 0

session_name="${selected%%$'\t'*}"
session_file="$SESSION_DIR/$session_name.kitty-session"
win_id=$(find_window "$session_name")

if [ -n "$win_id" ]; then
    xdotool windowactivate --sync "$win_id"
else
    # Apply TOML settings (cwd + launch line) to session file before launch
    cwd=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$session_name" cwd)
    program=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$session_name" program)
    args=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$session_name" args)

    if [ -n "$program" ]; then
        tmp=$(mktemp)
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
