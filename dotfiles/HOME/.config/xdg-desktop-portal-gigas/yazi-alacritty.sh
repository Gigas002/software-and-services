#!/usr/bin/env sh
# Custom yazi wrapper for xdg-desktop-portal-gigas using alacritty.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

directory="${XDP_GIGAS_DIRECTORY:-0}"
save="${XDP_GIGAS_SAVE:-0}"
path="${XDP_GIGAS_PATH:?XDP_GIGAS_PATH is required}"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
termcmd="${TERMCMD:-alacritty}"
title="${XDP_GIGAS_TITLE:-File Chooser}"

if [ "$save" = "1" ]; then
    exec "$termcmd" --title "$title" -e yazi --chooser-file="$out" -- "$path"
elif [ "$directory" = "1" ]; then
    cwd_file="${out}.cwd"
    trap 'rm -f "$cwd_file"' EXIT
    "$termcmd" --title "$title" -e yazi --chooser-file="$out" --cwd-file="$cwd_file" -- "$path"
    if [ ! -s "$out" ] && [ -s "$cwd_file" ]; then
        cat "$cwd_file" > "$out"
    fi
else
    exec "$termcmd" --title "$title" -e yazi --chooser-file="$out" -- "$path"
fi
