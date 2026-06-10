#!/usr/bin/env bash
# Generates the fzf item list — used for initial display and reload after changes.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

GLYPH_CIRCLE=$(printf '\xef\x84\x91')
GLYPH_CIRCLE_O=$(printf '\xef\x84\x8c')
ICON_ACTIVE=$'\033[32m'"${GLYPH_CIRCLE}"$'\033[0m'
ICON_INACTIVE=$'\033[2;37m'"${GLYPH_CIRCLE_O}"$'\033[0m'

find_window() { xdotool search --name "^kitty-session-$1$" 2>/dev/null | head -n1; }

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

printf '%s\n' "${active_items[@]}" "${inactive_items[@]}"
