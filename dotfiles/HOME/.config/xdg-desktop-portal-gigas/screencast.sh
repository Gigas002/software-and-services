#!/usr/bin/env sh
# ScreenCast with waycast, picking an output, a window (wayshot + jaq) or a
# region (waysip-ng) in tofi. A restored choice is reused without asking while its
# output or window still exists.
# Needs: waycast, wayshot, waysip (waysip-ng: `-f %o`), tofi, jaq.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
types="${XDP_GIGAS_TYPES:-monitor}"
restore="${XDP_GIGAS_RESTORE:-}"

cursor=""
if [ "${XDP_GIGAS_CURSOR:-hidden}" = "embedded" ]; then
    cursor="-c"
fi

offers() {
    case ",$types," in *",$1,"*) return 0 ;; esac
    return 1
}

has_output() {
    wayshot --no-config -l | grep -qxF -- "$1"
}

has_window() {
    wayshot --no-config --list-toplevels-json | jaq -e --arg id "$1" 'any(.[]; .identifier == $id)' >/dev/null
}

# Streams "<kind> <restore text>", replacing this shell with waycast.
cast() {
    kind="$1"
    shift
    case "$1" in
    output)
        printf '%s output %s\n' "$kind" "$2" > "$out"
        exec waycast --pipewire $cursor -o "$2"
        ;;
    toplevel)
        printf '%s toplevel %s\n' "$kind" "$2" > "$out"
        exec waycast --pipewire $cursor --toplevel "$2"
        ;;
    region)
        printf '%s region %s %s\n' "$kind" "$2" "$3" > "$out"
        exec waycast --pipewire $cursor -o "$2" -G "$3"
        ;;
    esac
}

# A restore: the same source again, when it's still there.
set -- $restore
case "${1:-}" in
output)
    if offers monitor && [ -n "${2:-}" ] && has_output "$2"; then cast monitor output "$2"; fi
    ;;
toplevel)
    if offers window && [ -n "${2:-}" ] && has_window "$2"; then cast window toplevel "$2"; fi
    ;;
region)
    if offers monitor && [ -n "${3:-}" ] && has_output "$2"; then
        name="$2"
        shift 2
        cast monitor region "$name" "$*"
    fi
    ;;
esac

# The menu: one line per output, a region, and one per window.
menu="$(
    if offers monitor; then
        wayshot --no-config -l | sed 's/^/Monitor: /'
        printf 'Region…\n'
    fi
    if offers window; then
        wayshot --no-config --list-toplevels-json |
            jaq -r '.[] | "Window: \(.app_id) — \(.title) [\(.identifier)]"'
    fi
)"
# A short prompt (`Isocast: ` for dev.isocast.Isocast): tofi lists the entries to its right,
# so a long one leaves them no room.
app="${XDP_GIGAS_APP_ID:-share}"
choice="$(printf '%s\n' "$menu" | "$script_dir/_tofi-dmenu.sh" "${app##*.}: ")" || choice=""

case "$choice" in
"Monitor: "*)
    cast monitor output "${choice#Monitor: }"
    ;;
"Region…")
    picked="$(waysip -f '%o %x,%y %wx%h')" || exit 0
    [ -n "$picked" ] || exit 0
    cast monitor region "${picked%% *}" "${picked#* }"
    ;;
"Window: "*)
    id="${choice##*\[}"
    cast window toplevel "${id%\]}"
    ;;
esac

# Nothing picked: exit 0 without a node id cancels.
exit 0
