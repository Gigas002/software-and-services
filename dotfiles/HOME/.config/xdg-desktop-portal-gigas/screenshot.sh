#!/usr/bin/env sh
# Screenshot portal script using wayshot + waysip, frozen by wayfreeze.
# Uses --no-config so user wayshot defaults (stdout=true, encoding=jxl) do not
# interfere with portal PNG file capture.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
image_out="${XDP_GIGAS_IMAGE_OUT:?XDP_GIGAS_IMAGE_OUT is required}"

if [ "${XDP_GIGAS_INTERACTIVE:-0}" = "1" ]; then
    # Select and capture while the screen is frozen; exit 10 marks a cancelled selection.
    status=0
    wayfreeze -- sh -c '
        geom="$(waysip -d)" && [ -n "$geom" ] || exit 10
        exec wayshot --no-config -G "$geom" --encoding png "$1"
    ' sh "$image_out" || status=$?
    if [ "$status" -eq 10 ]; then
        : > "$out"
        exit 0
    elif [ "$status" -ne 0 ]; then
        exit "$status"
    fi
else
    wayshot --no-config --encoding png "$image_out"
fi

printf '%s\n' "$image_out" > "$out"
