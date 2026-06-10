#!/usr/bin/env bash
# kittpicc.toml reader/writer — all TOML operations for the session picker.
# Usage: kittpicc-config.sh <command> [args...]
#
# Commands:
#   list                              — print "file\tname" for every session
#   get <file> <field>                — print one field (name|cwd|program|args)
#   add <file> <name> [cwd] [program] [args...] — append a new [[session]] block
#   delete <file>                     — remove a [[session]] block
#   detect <file> <session-file>      — auto-populate TOML from a saved session file
#   rename <file> <new-name>          — update the display name of a session
#   find_by_cwd <path>                — print file key whose cwd matches path
#   picker <field>                    — print a field from the [picker] section

KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"
TOML="${KITTPICC_TOML:-$KITTPICC_DIR/kittpicc.toml}"

cmd="$1"; shift

case "$cmd" in

list)
    awk '
        /^\[\[session\]\]/ {
            if (file != "") print file "\t" name
            file=""; name=""
        }
        /^file = /    { match($0, /"([^"]*)"/, a); file=a[1] }
        /^name = /    { match($0, /"([^"]*)"/, a); name=a[1] }
        END { if (file != "") print file "\t" name }
    ' "$TOML" 2>/dev/null
    ;;

get)
    target="$1"; field="$2"
    awk -v t="$target" -v f="$field" '
        function emit() {
            if      (f=="name")    print name
            else if (f=="cwd")     print cwd
            else if (f=="program") print program
            else if (f=="args")    print args
        }
        /^\[\[session\]\]/ {
            if (file == t) { emit(); done=1; exit }
            file=""; name=""; cwd=""; program=""; args=""
        }
        /^file = /    { match($0, /"([^"]*)"/, a); file=a[1] }
        /^name = /    { match($0, /"([^"]*)"/, a); name=a[1] }
        /^cwd = /     { match($0, /"([^"]*)"/, a); cwd=a[1] }
        /^program = / { match($0, /"([^"]*)"/, a); program=a[1] }
        /^args = / {
            match($0, /\[([^\]]*)\]/, a)
            s=a[1]; gsub(/"/, "", s); gsub(/,[ \t]*/, " ", s)
            gsub(/^[ \t]+|[ \t]+$/, "", s); args=s
        }
        END { if (!done && file == t) emit() }
    ' "$TOML" 2>/dev/null
    ;;

add)
    file="$1"; name="$2"; cwd="$3"; program="$4"; shift 4
    if [ $# -gt 0 ]; then
        parts=()
        for a in "$@"; do parts+=("\"$a\""); done
        args_toml="[$(IFS=', '; echo "${parts[*]}")]"
    fi
    {
        echo ""
        echo "[[session]]"
        echo "file = \"$file\""
        echo "name = \"$name\""
        [ -n "$cwd" ]       && echo "cwd = \"$cwd\""
        [ -n "$program" ]   && echo "program = \"$program\""
        [ -n "$args_toml" ] && echo "args = $args_toml"
    } >> "$TOML"
    ;;

delete)
    target="$1"
    tmp=$(mktemp)
    # Two-pass awk: first pass records all lines and block boundaries,
    # second pass (in END) reprints everything except the target block
    # and the blank separator line that precedes it.
    awk -v target="$target" '
        { lines[NR]=$0 }
        /^\[\[session\]\]/ { blocks[++nb]=NR; block_file[nb]="" }
        /^file = / { match($0, /"([^"]*)"/, a); block_file[nb]=a[1] }
        END {
            skip=-1
            for (i=1; i<=nb; i++)
                if (block_file[i]==target) { skip=i; break }
            for (i=1; i<=NR; i++) {
                b=0
                for (j=1; j<=nb; j++) {
                    e = (j<nb) ? blocks[j+1]-1 : NR
                    if (i>=blocks[j] && i<=e) { b=j; break }
                }
                if (skip>0 && i==blocks[skip]-1 && lines[i]=="") continue
                if (b != skip) print lines[i]
            }
        }
    ' "$TOML" > "$tmp" && mv "$tmp" "$TOML"
    ;;

detect)
    file="$1"; session_path="$2"
    [ -f "$session_path" ] || exit 1

    cwd=$(grep -m1 '^cd ' "$session_path" 2>/dev/null | awk '{print $2}')
    cwd=$(printf '%s' "$cwd" | sed "s|^$HOME|~|")

    launch_line=$(grep -m1 '^launch ' "$session_path" 2>/dev/null)
    clean=$(printf '%s' "$launch_line" \
        | sed -E "s/'kitty-unserialize-data=[^']*'//g; s/'--title=[^']*'//g" \
        | sed -E 's/^launch[[:space:]]+//; s/^[[:space:]]*//')

    read -r -a parts <<< "$clean"
    program="${parts[0]##*/}"
    args_array=("${parts[@]:1}")

    if [ -z "$program" ]; then
        raw=$(grep -m1 'cmd_at_shell_startup' "$session_path" 2>/dev/null \
            | grep -oP '"cmd_at_shell_startup":\s*"\K[^"]+')
        if [ -n "$raw" ]; then
            read -r -a parts <<< "$raw"
            program="${parts[0]##*/}"
            args_array=("${parts[@]:1}")
        fi
    fi
    if [ -z "$program" ]; then
        array_content=$(grep -m1 'cmd_at_shell_startup' "$session_path" 2>/dev/null \
            | grep -oP '"cmd_at_shell_startup":\s*\[\K[^\]]+')
        if [ -n "$array_content" ]; then
            readarray -t items < <(printf '%s' "$array_content" | grep -oP '"[^"]+"' | tr -d '"')
            program="${items[0]##*/}"
            args_array=("${items[@]:1}")
        fi
    fi

    existing_name=$("$0" get "$file" name 2>/dev/null)
    if [ -n "$existing_name" ]; then
        display_name="$existing_name"
        "$0" delete "$file"
    else
        display_name=$(echo "$file" | tr '-' ' ' \
            | awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1))substr($i,2)}1')
    fi

    "$0" add "$file" "$display_name" "$cwd" "$program" "${args_array[@]}"
    ;;

rename)
    file="$1"; new_name="$2"
    tmp=$(mktemp)
    # in_block is set when we find the target file= line and cleared at the next
    # [[session]] header, so only the matching block's name= line is replaced.
    awk -v target="$file" -v newname="$new_name" '
        /^\[\[session\]\]/ { in_block=0 }
        /^file = / { match($0, /"([^"]*)"/, a); if (a[1]==target) in_block=1 }
        in_block && /^name = / { print "name = \"" newname "\""; next }
        { print }
    ' "$TOML" > "$tmp" && mv "$tmp" "$TOML"
    ;;

find_by_cwd)
    target=$(printf '%s' "$1" | sed "s|^$HOME|~|" | sed 's|/*$||')
    awk -v t="$target" '
        /^\[\[session\]\]/ {
            if (cwd == t) { print file; done=1; exit }
            file=""; cwd=""
        }
        /^file = /    { match($0, /"([^"]*)"/, a); file=a[1] }
        /^cwd = /     { match($0, /"([^"]*)"/, a); cwd=a[1] }
        END { if (!done && cwd == t) print file }
    ' "$TOML" 2>/dev/null
    ;;

picker)
    field="$1"
    awk -v f="$field" '
        /^\[picker\]/ { in_picker=1; next }
        /^\[/ && !/^\[picker\]/ { in_picker=0 }
        in_picker && /^extensions = / {
            if (f=="extensions") {
                match($0, /\[([^\]]*)\]/, a)
                s=a[1]; gsub(/"/, "", s); gsub(/,[ \t]*/, " ", s)
                gsub(/^[ \t]+|[ \t]+$/, "", s); print s; exit
            }
        }
        in_picker && /^maxdepth = / {
            if (f=="maxdepth") { match($0, /= *([0-9]+)/, a); print a[1]; exit }
        }
        in_picker && /^exclude = / {
            if (f=="exclude") {
                match($0, /\[([^\]]*)\]/, a)
                s=a[1]; gsub(/"/, "", s); gsub(/,[ \t]*/, " ", s)
                gsub(/^[ \t]+|[ \t]+$/, "", s); print s; exit
            }
        }
    ' "$TOML" 2>/dev/null
    ;;

*)
    echo "kittpicc-config.sh: unknown command '$cmd'" >&2
    exit 1
    ;;

esac
