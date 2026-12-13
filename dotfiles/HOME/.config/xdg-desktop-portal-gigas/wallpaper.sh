#!/usr/bin/env sh
# Wallpaper portal script using hyprpaper (0.8.x IPC), with imgvwr preview
# and tofi-rs confirmation.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
path="${XDP_GIGAS_PATH:?XDP_GIGAS_PATH is required}"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"

if [ "${XDP_GIGAS_SHOW_PREVIEW:-0}" = "1" ]; then
    imgvwr "$path" >/dev/null 2>&1 &
    preview_pid=$!
    trap 'kill "$preview_pid" 2>/dev/null || true' EXIT INT TERM

    choice="$(printf 'Apply\nCancel\n' \
        | "$script_dir/_tofi-dmenu.sh" 'Apply wallpaper? ')" || choice="Cancel"
    kill "$preview_pid" 2>/dev/null || true
    trap - EXIT INT TERM

    if [ "$choice" != "Apply" ]; then
        printf 'cancel\n' > "$out"
        exit 0
    fi
fi

hyprctl hyprpaper wallpaper ",$path,cover" >/dev/null
: > "$out"
