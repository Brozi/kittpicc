#!/usr/bin/env bash
# Opens an fzf file picker rooted at LAUNCH_CWD.
# If a session already exists for that directory, launches/focuses it instead.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

cwd="${LAUNCH_CWD:-$PWD}"
cwd="${cwd%/}"

find_window() { xdotool search --name "kitty-session-$1" 2>/dev/null | head -n1; }

# Check if a session already exists for this cwd
existing=$("$SCRIPTS_DIR/kittpicc-config.sh" find_by_cwd "$cwd")
if [ -n "$existing" ]; then
    session_file="$SESSION_DIR/$existing.kitty-session"
    win_id=$(find_window "$existing")
    if [ -n "$win_id" ]; then
        xdotool windowactivate --sync "$win_id"
    else
        program=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$existing" program)
        args=$("$SCRIPTS_DIR/kittpicc-config.sh" get "$existing" args)
        if [ -n "$program" ]; then
            tmp=$(mktemp)
            awk -v cwd="$cwd" -v program="$program" -v args="$args" -v q="'" '
                /^cd / && cwd != "" { print "cd " cwd; next }
                !done && /^launch / {
                    id = ""; s = $0
                    if (sub(/.*kitty-unserialize-data=\{"id": /, "", s)) {
                        match(s, /^[0-9]+/); id = substr(s, 1, RLENGTH)
                    }
                    if (id != "") line = "launch " q "kitty-unserialize-data={\"id\": " id "}" q
                    else line = "launch"
                    line = line " " program
                    if (args != "") line = line " " args
                    print line; done=1; next
                }
                { print }
            ' "$session_file" > "$tmp" && mv "$tmp" "$session_file"
        fi
        kitty --detach --title "kitty-session-$existing" --session "$session_file"
    fi
    exit 0
fi

# No session yet — open file picker
extensions=$("$SCRIPTS_DIR/kittpicc-config.sh" picker extensions)
maxdepth=$("$SCRIPTS_DIR/kittpicc-config.sh" picker maxdepth)
[ -z "$maxdepth" ] && maxdepth=3
[ -z "$extensions" ] && extensions="py sh toml conf md lua js ts json yaml yml"

ext_regex=$(echo "$extensions" | tr ' ' '|')

file=$(find "$cwd" -maxdepth "$maxdepth" -type f \
    | grep -E "\.($ext_regex)$" \
    | sort \
    | fzf --prompt="pick file:  " \
          --height=100% --border=none --layout=reverse \
          --input-border=rounded --list-border=rounded --preview-border=rounded \
          --preview 'bat --style=snip --color=always {} 2>/dev/null' \
          --preview-window 'right:60%' \
          --header="↵ create session · esc cancel")

[ -z "$file" ] && exit 0

file_rel="${file#$cwd/}"

name=$(basename "$cwd" | tr ' ' '-' | tr -cd '[:alnum:]-_' | tr '[:upper:]' '[:lower:]')
[ -z "$name" ] && exit 1

display_name=$(basename "$cwd" | tr '_-' ' ' \
    | awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1))substr($i,2)}1')

if [ -f "$SESSION_DIR/$name.kitty-session" ]; then
    i=2
    while [ -f "$SESSION_DIR/${name}-${i}.kitty-session" ]; do ((i++)); done
    name="${name}-${i}"
fi

session_file="$SESSION_DIR/$name.kitty-session"
cwd_tilde=$(printf '%s' "$cwd" | sed "s|^$HOME|~|")

cat > "$session_file" <<EOF
cd $cwd_tilde

launch nvim $file_rel
EOF

"$SCRIPTS_DIR/kittpicc-config.sh" add "$name" "$display_name" "$cwd_tilde" "nvim" "$file_rel"

kitty --detach --title "kitty-session-$name" --session "$session_file"
