#!/usr/bin/env bash
# Opens an fzf file picker rooted at LAUNCH_CWD and creates a session from the chosen file.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

cwd="${LAUNCH_CWD:-$PWD}"
cwd="${cwd%/}"

extensions=$("$SCRIPTS_DIR/kittpicc-config.sh" picker extensions)
maxdepth=$("$SCRIPTS_DIR/kittpicc-config.sh" picker maxdepth)
excludes=$("$SCRIPTS_DIR/kittpicc-config.sh" picker exclude)
[ -z "$maxdepth" ] && maxdepth=3
[ -z "$extensions" ] && extensions="py sh toml conf md lua js ts json yaml yml"

ext_regex=$(echo "$extensions" | tr ' ' '|')

# Build -not -path exclusion args from space-separated exclude list
exclude_args=()
for excl in $excludes; do
    exclude_args+=(-not -path "*/$excl/*")
done

file=$(find "$cwd" -maxdepth "$maxdepth" -type f "${exclude_args[@]}" 2>/dev/null \
    | grep -E "(\.($ext_regex)$|/\.[^/]+$)" \
    | sort \
    | fzf --prompt="pick file:  " \
          --height=100% --border=none --layout=reverse \
          --list-border=rounded --preview-border=rounded \
          --info=hidden \
          --preview 'bat --style=snip --color=always {} 2>/dev/null' \
          --preview-window 'right:60%' \
          --header="↵ create session · esc cancel")

# exec replaces this process with a fresh picker so the overlay stays alive
# when the user cancels the file picker with esc.
[ -z "$file" ] && exec "$SCRIPTS_DIR/kittpicc.sh"

file_rel="${file#$cwd/}"

filename=$(basename "$file_rel" | sed 's/^\.//')   # strip leading dot
stem=$(echo "$filename" | sed 's/\.[^.]*$//')     # strip extension
name=$(echo "$stem" | tr ' ' '-' | tr -cd '[:alnum:]_-' | tr '[:upper:]' '[:lower:]')
[ -z "$name" ] && exit 1

display_name=$(echo "$stem" | tr '_-' ' ' \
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
