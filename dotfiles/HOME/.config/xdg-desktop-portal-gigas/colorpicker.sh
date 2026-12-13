#!/usr/bin/env sh
# PickColor portal script using waysip (single point) + waypicker, frozen by
# wayfreeze.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"

# Pick a point and read its pixel while the screen is frozen.
color="$(wayfreeze -- sh -c '
        point="$(waysip -p)" && [ -n "$point" ] || exit 1
        exec waypicker -f hex "$point"
    ')" || {
    : > "$out"
    exit 0
}

if [ -z "$color" ]; then
    : > "$out"
    exit 0
fi

printf '%s\n' "$color" > "$out"
