#!/usr/bin/env sh
# Background on Hyprland. App states from hyprctl (a window's class is
# its app id), the background prompt in tofi, autostart entries in
# ~/.config/autostart.
# Needs: hyprctl, jaq, tofi.

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"

case "${XDP_GIGAS_MODE:-}" in
app-state)
    active="$(hyprctl activewindow -j | jaq -r '.class // empty')"
    hyprctl clients -j | jaq -r '.[].class | select(. != "")' | sort -u |
        while IFS= read -r class; do
            if [ "$class" = "$active" ]; then
                printf '%s active\n' "$class"
            else
                printf '%s running\n' "$class"
            fi
        done > "$out"
    ;;
notify)
    name="${XDP_GIGAS_NAME:-${XDP_GIGAS_APP_ID:-An app}}"
    allow="Allow"
    forbid="Forbid"
    choice="$(printf '%s\n%s\n%s\n' "$allow" "Allow this time" "$forbid" |
        "$script_dir/_tofi-dmenu.sh" "Run $name in the background? ")" || choice=""
    case "$choice" in
    "$allow") printf 'allow\n' > "$out" ;;
    "$forbid") printf 'forbid\n' > "$out" ;;
    *) printf 'allow-once\n' > "$out" ;;
    esac
    ;;
autostart)
    app_id="${XDP_GIGAS_APP_ID:?XDP_GIGAS_APP_ID is required}"
    dir="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
    entry="$dir/$app_id.desktop"
    if [ "${XDP_GIGAS_ENABLE:-0}" != "1" ]; then
        rm -f -- "$entry"
        exit 0
    fi
    # Exec= quoting (desktop entry spec): every argument in double quotes with
    # \, ", ` and $ escaped; then every backslash doubled, as the string escape
    # rule applies first.
    exec_line=""
    while IFS= read -r arg; do
        quoted="$(printf '%s' "$arg" | sed 's/[\\"`$]/\\&/g; s/\\/\\\\/g')"
        exec_line="$exec_line${exec_line:+ }\"$quoted\""
    done < "${XDP_GIGAS_COMMANDLINE_FILE:?XDP_GIGAS_COMMANDLINE_FILE is required}"
    mkdir -p "$dir"
    {
        printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\n' "$app_id" "$exec_line"
        if [ "${XDP_GIGAS_DBUS_ACTIVATABLE:-0}" = "1" ]; then
            printf 'DBusActivatable=true\n'
        fi
    } > "$entry"
    ;;
*)
    printf 'background.sh: unknown mode %s\n' "${XDP_GIGAS_MODE:-}" >&2
    exit 1
    ;;
esac
