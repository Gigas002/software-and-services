#!/usr/bin/env sh
# Email through xdg-email (xdg-utils), which opens the default mail
# client's composer (mailto: handler).

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

set --
if [ -n "${XDP_GIGAS_SUBJECT:-}" ]; then
    set -- "$@" --subject "$XDP_GIGAS_SUBJECT"
fi
if [ -s "${XDP_GIGAS_BODY_FILE:-}" ]; then
    set -- "$@" --body "$(cat "$XDP_GIGAS_BODY_FILE")"
fi

# Newline-separated lists: split on newlines only.
nl='
'
old_ifs=$IFS
IFS=$nl
for address in ${XDP_GIGAS_CC:-}; do
    set -- "$@" --cc "$address"
done
for address in ${XDP_GIGAS_BCC:-}; do
    set -- "$@" --bcc "$address"
done
if [ -s "${XDP_GIGAS_ATTACHMENTS_FILE:-}" ]; then
    while IFS= read -r attachment; do
        [ -n "$attachment" ] && set -- "$@" --attach "$attachment"
    done < "$XDP_GIGAS_ATTACHMENTS_FILE"
fi
for address in ${XDP_GIGAS_TO:-}; do
    set -- "$@" "$address"
done
IFS=$old_ifs

exec xdg-email "$@"
