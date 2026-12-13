#!/usr/bin/env sh
# DynamicLauncher with tofi. An app (e.g. a browser's "install web app") asks to
# add a launcher: tofi offers the suggested name, prompted with what it adds; picking it confirms,
# Esc cancels. Typing another name renames the launcher, when your tofi config allows
# input that matches no entry ([matching] require = false). The icon is the app's own
# (tofi can't show images).
#
# Install tokens (installing without asking) go only to the app ids listed in
# XDP_GIGAS_TRUSTED_APPS (space-separated; set it under [dynamiclauncher.env]); by
# default no app gets one.
# Needs: tofi.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
app_id="${XDP_GIGAS_APP_ID:-}"

case "${XDP_GIGAS_MODE:-}" in
prepare)
    name="${XDP_GIGAS_NAME:-$app_id}"
    if [ "${XDP_GIGAS_LAUNCHER_TYPE:-}" = "webapp" ] && [ -n "${XDP_GIGAS_TARGET:-}" ]; then
        what="web app $XDP_GIGAS_TARGET"
    else
        what="launcher"
    fi
    entry="$name"
    chosen="$(printf '%s\n' "$entry" |
        "$script_dir/_tofi-dmenu.sh" "${app_id:-An app} adds a $what: ")" || chosen=""
    # The entry confirms the suggested name; any other text is a new name (the portal
    # keeps the suggested one when the app doesn't let it change).
    if [ "$chosen" = "$entry" ]; then
        chosen="$name"
    fi
    printf '%s\n' "$chosen" > "$out"
    ;;
token)
    for trusted in ${XDP_GIGAS_TRUSTED_APPS:-}; do
        if [ "$trusted" = "$app_id" ]; then
            printf 'allow\n' > "$out"
            exit 0
        fi
    done
    ;;
*)
    printf 'dynamiclauncher.sh: unknown mode %s\n' "${XDP_GIGAS_MODE:-}" >&2
    exit 1
    ;;
esac
