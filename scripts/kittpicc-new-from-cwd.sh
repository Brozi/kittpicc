#!/usr/bin/env bash
# Opens an fzf file picker rooted at LAUNCH_CWD and creates a session from the chosen file.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

cwd="${LAUNCH_CWD:-$PWD}"
cwd="${cwd%/}"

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

name=$(basename "$cwd" | tr ' ' '-' | tr -cd '[:alnum:]_-' | tr '[:upper:]' '[:lower:]')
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
