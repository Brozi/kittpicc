#!/usr/bin/env bash
# Fires on the fzf load event (after items are fully loaded).
# Resizes the preview window and jumps to a pending cursor position after rename.
# Usage: kittpicc-select.sh <pos-file>

POS_FILE="$1"
pos=$(cat "$POS_FILE" 2>/dev/null)
# Clear immediately so a subsequent load event (e.g. another reload) doesn't
# re-apply a stale position written by an earlier rename.
> "$POS_FILE"

actions="change-preview-window(right:$((FZF_COLUMNS-46)))"
[ -n "$pos" ] && actions="pos($pos)+$actions"
printf "%s" "$actions"
