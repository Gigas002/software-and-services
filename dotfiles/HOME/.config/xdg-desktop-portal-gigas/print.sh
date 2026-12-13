#!/usr/bin/env sh
# Print with CUPS (lp, lpstat), picking the printer in tofi. Keeps the
# app's settings and maps printer, n-copies and duplex to lp; other settings
# (page ranges, scaling) are left to the printer's defaults.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
settings="${XDP_GIGAS_SETTINGS_FILE:?XDP_GIGAS_SETTINGS_FILE is required}"

setting() {
    sed -n "s/^$1=//p" "$settings" | tail -n 1
}

pick_printer() {
    lpstat -e | "$script_dir/_tofi-dmenu.sh" "Printer: " || true
}

case "${XDP_GIGAS_MODE:-}" in
prepare)
    printer="$(pick_printer)"
    if [ -z "$printer" ]; then
        : > "$out"
        exit 0
    fi
    { grep -v '^printer=' "$settings" || true; printf 'printer=%s\n' "$printer"; } > "$out"
    ;;
print)
    document="${XDP_GIGAS_FILE:?XDP_GIGAS_FILE is required}"
    printer="$(setting printer)"
    [ -n "$printer" ] || printer="$(pick_printer)"
    if [ -z "$printer" ]; then
        printf 'cancel\n' > "$out"
        exit 0
    fi
    set -- -d "$printer"
    copies="$(setting n-copies)"
    [ -n "$copies" ] && set -- "$@" -n "$copies"
    case "$(setting duplex)" in
    simplex) set -- "$@" -o sides=one-sided ;;
    horizontal) set -- "$@" -o sides=two-sided-long-edge ;;
    vertical) set -- "$@" -o sides=two-sided-short-edge ;;
    esac
    title="${XDP_GIGAS_TITLE:-}"
    [ -n "$title" ] && set -- "$@" -t "$title"
    lp "$@" -- "$document" >/dev/null
    ;;
*)
    printf 'print.sh: unknown mode %s\n' "${XDP_GIGAS_MODE:-}" >&2
    exit 1
    ;;
esac
