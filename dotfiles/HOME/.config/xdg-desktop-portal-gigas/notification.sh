#!/usr/bin/env sh
# Notification portal script talking directly to notred over D-Bus (busctl)
# and closing notifications via notredctl (no notify-send required).
# Tracks app_id:notification_id -> freedesktop notification ID under $XDG_RUNTIME_DIR.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

mode="${XDP_GIGAS_MODE:?XDP_GIGAS_MODE is required}"
notif_id="${XDP_GIGAS_NOTIFICATION_ID:?XDP_GIGAS_NOTIFICATION_ID is required}"
app_id="${XDP_GIGAS_APP_ID:-portal}"

state_dir="${XDG_RUNTIME_DIR:-/tmp}/xdg-desktop-portal-gigas-notred"
mkdir -p "$state_dir"
key_name="$(printf '%s__%s' "$app_id" "$notif_id" | tr -c 'A-Za-z0-9._-' '_')"
id_file="$state_dir/$key_name"

case "$mode" in
    add)
        case "${XDP_GIGAS_PRIORITY:-normal}" in
            low)         urgency=0 ;;
            high|urgent) urgency=2 ;;
            *)           urgency=1 ;;
        esac

        replace_id=0
        if [ -f "$id_file" ]; then
            prev_id="$(cat "$id_file" 2>/dev/null || true)"
            case "$prev_id" in
                ''|*[!0-9]*) replace_id=0 ;;
                *)           replace_id="$prev_id" ;;
            esac
        fi

        reply="$(busctl --user call -- \
            org.freedesktop.Notifications \
            /org/freedesktop/Notifications \
            org.freedesktop.Notifications \
            Notify \
            'susssasa{sv}i' \
            "$app_id" \
            "$replace_id" \
            "${XDP_GIGAS_ICON:-}" \
            "${XDP_GIGAS_TITLE:-$app_id}" \
            "${XDP_GIGAS_BODY:-}" \
            0 \
            1 "urgency" y "$urgency" \
            -1)"

        fdn_id="${reply#u }"
        case "$fdn_id" in
            ''|*[!0-9]*) ;;
            *) printf '%s\n' "$fdn_id" > "$id_file" ;;
        esac
        ;;
    remove)
        if [ -f "$id_file" ]; then
            fdn_id="$(cat "$id_file" 2>/dev/null || true)"
            rm -f "$id_file"
            case "$fdn_id" in
                ''|*[!0-9]*) ;;
                *)
                    notredctl close "$fdn_id" >/dev/null 2>&1 \
                        || busctl --user call -- \
                            org.freedesktop.Notifications \
                            /org/freedesktop/Notifications \
                            org.freedesktop.Notifications \
                            CloseNotification \
                            u "$fdn_id" >/dev/null 2>&1 \
                        || true
                    ;;
            esac
        fi
        ;;
    *)
        printf 'unknown notification mode: %s\n' "$mode" >&2
        exit 1
        ;;
esac
