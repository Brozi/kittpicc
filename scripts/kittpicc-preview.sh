#!/usr/bin/env bash
# Renders a bat preview of the primary file opened in a kitty session.
# Called via fzf --preview; receives the session name as $1.
#
# File resolution order:
#   1. "# kittpicc-preview: <path>" comment in the session file (explicit override)
#   2. First nvim file from a direct launch line:  launch ... nvim [-flags] file
#   3. First nvim file from a JSON array:  ["nvim", "file"]
#   4. First nvim file from a JSON string: "nvim file"
#   5. The session file itself as a fallback

KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
SESSION_DIR="$KITTPICC_DIR/sessions"

session="$1"
session_file="$SESSION_DIR/$session.kitty-session"

# 1. Explicit override via comment
preview_file=$(grep -m1 '^# kittpicc-preview:' "$session_file" 2>/dev/null \
    | sed 's/^# kittpicc-preview: *//')

if [ -z "$preview_file" ]; then
    cwd=$(grep -m1 '^cd ' "$session_file" 2>/dev/null | awk '{print $2}')
    cwd="${cwd/#\~/$HOME}"

    # 2. Direct launch args
    file=$(grep '^launch' "$session_file" 2>/dev/null \
        | grep -oP '\bnvim\s+(?:-\S+\s+)*\K[^"'\''\s]+' | head -1)

    # 3. JSON array
    if [ -z "$file" ]; then
        file=$(grep 'cmd_at_shell_startup' "$session_file" 2>/dev/null \
            | grep -oP '"[^"]*n?vim[^"]*",\s*"\K[^"]+' | head -1)
    fi

    # 4. JSON string
    if [ -z "$file" ]; then
        file=$(grep 'cmd_at_shell_startup' "$session_file" 2>/dev/null \
            | grep -oP '"cmd_at_shell_startup":\s*"[^"]*n?vim\s+(?:-\S+\s+)*\K[^"\s]+')
    fi

    [ -n "$file" ] && preview_file="${cwd:+$cwd/}$file"
fi

preview_file="${preview_file/#\~/$HOME}"

if [ -n "$preview_file" ] && [ -f "$preview_file" ]; then
    bat --style=snip --color=always --map-syntax='*.conf:INI' "$preview_file" 2>/dev/null \
        || cat "$preview_file"
else
    bat --style=snip --color=always --language=bash "$session_file" 2>/dev/null \
        || cat "$session_file"
fi
