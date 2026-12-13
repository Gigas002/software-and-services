#!/usr/bin/env sh
# Session Inhibit portal script using systemd-inhibit.
# Holds the inhibition lock until Request.Close terminates this process.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

what=""
append_what() {
    if [ -z "$what" ]; then
        what="$1"
    else
        case ":$what:" in
            *":$1:"*) ;;
            *) what="$what:$1" ;;
        esac
    fi
}

old_ifs="$IFS"
IFS=","
for flag in ${XDP_GIGAS_FLAGS:-}; do
    case "$flag" in
        logout|user-switch) append_what "shutdown" ;;
        suspend)            append_what "sleep" ;;
        idle)               append_what "idle" ;;
    esac
done
IFS="$old_ifs"

if [ -z "$what" ]; then
    what="idle:sleep"
fi

exec systemd-inhibit \
    --what="$what" \
    --who="${XDP_GIGAS_APP_ID:-xdg-desktop-portal-gigas}" \
    --why="${XDP_GIGAS_REASON:-Inhibited via XDG portal}" \
    --mode=block \
    sleep infinity
