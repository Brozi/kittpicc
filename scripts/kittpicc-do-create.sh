#!/usr/bin/env bash
# Creates a new .kitty-session file from a template and opens it in nvim.
# Usage: kittpicc-do-create.sh <name> <session-dir>

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
TEMPLATE="$KITTPICC_DIR/templates/session.template"

name="$1"
SESSION_DIR="$2"

display_name="$name"
name=$(printf '%s' "$name" | tr ' ' '-' | tr -cd '[:alnum:]-_')
[ -z "$name" ] && exit 1

session_file="$SESSION_DIR/$name.kitty-session"
[ -f "$session_file" ] && exit 1

if [ -f "$TEMPLATE" ]; then
    cp "$TEMPLATE" "$session_file"
else
    cat > "$session_file" << 'EOF'
# kittpicc-preview:

cd ~

# ── Tabs & windows ────────────────────────────────────────────────────────────
# new_tab <title>   — start a new tab
# new_window        — add a window (pane) to the current tab

launch zsh
# launch nvim
EOF
fi

"$SCRIPTS_DIR/kittpicc-config.sh" add "$name" "$display_name" "" "" 2>/dev/null

kitty --detach --title "kitty-edit-$name" nvim "$session_file"
