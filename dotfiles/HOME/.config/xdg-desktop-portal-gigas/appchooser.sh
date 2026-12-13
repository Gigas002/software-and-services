#!/usr/bin/env sh
# AppChooser portal script using tofi-rs (dmenu mode).

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
choices="${XDP_GIGAS_CHOICES_FILE:?XDP_GIGAS_CHOICES_FILE is required}"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
last_choice="${XDP_GIGAS_LAST_CHOICE:-}"
prompt="${XDP_GIGAS_TITLE:-Open with}: "

picked="$({
    if [ -n "$last_choice" ] && grep -Fxq -- "$last_choice" "$choices"; then
        printf '%s\n' "$last_choice"
        grep -Fxv -- "$last_choice" "$choices" || true
    else
        cat "$choices"
    fi
} | "$script_dir/_tofi-dmenu.sh" "$prompt")" || {
    : > "$out"
    exit 0
}

if [ -z "$picked" ]; then
    : > "$out"
    exit 0
fi

printf '%s\n' "$picked" > "$out"
