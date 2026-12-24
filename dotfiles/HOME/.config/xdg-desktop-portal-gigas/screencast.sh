#!/usr/bin/env sh
# ScreenCast with waycast, picking an output, a workspace (Hyprland: its output, frozen while
# another one is shown), a window (wayshot + jaq) or a
# region (waysip-ng) in tofi. A restored choice is reused without asking while its
# output or window still exists.
# Needs: waycast, wayshot, waysip (waysip-ng: `-f %o`), tofi, jaq; for workspaces hyprctl, socat.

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

# Workspaces of Hyprland as "<id>\t<output>\t<shown: true|false>\t<name>", special ones left
# out; none elsewhere.
workspaces() {
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v socat >/dev/null || return 0
    shown="$(hyprctl monitors -j | jaq -c '[.[].activeWorkspace.id]')" || return 0
    hyprctl workspaces -j | jaq -r --argjson shown "$shown" '
        sort_by(.id)[] | select(.name | startswith("special") | not) |
        .id as $id | "\($id)\t\(.monitor)\t\(any($shown[]; . == $id))\t\(.name)"'
}

# Streams "<kind> <restore text>", replacing this shell with waycast.
cast() {
    kind="$1"
    shift
    case "$1" in
    output)
        printf '%s output %s\n' "$kind" "$2" > "$out"
        exec waycast --pipewire --fps 60 $cursor -o "$2"
        ;;
    toplevel)
        printf '%s toplevel %s\n' "$kind" "$2" > "$out"
        exec waycast --pipewire --fps 60 $cursor --toplevel "$2"
        ;;
    workspace)
        # The output, frozen while it shows another workspace. The guard gets this shell's
        # pid, which waycast keeps.
        printf '%s workspace %s %s\n' "$kind" "$2" "$3" > "$out"
        "$script_dir/_workspace-guard.sh" "$$" "$2" "$3" </dev/null >/dev/null 2>&1 &
        exec waycast --pipewire --fps 60 $cursor -o "$3"
        ;;
    region)
        printf '%s region %s %s\n' "$kind" "$2" "$3" > "$out"
        exec waycast --pipewire --fps 60 $cursor -o "$2" -G "$3"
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
workspace)
    # Only while it's shown: a restore never switches workspaces by itself.
    if offers monitor && [ -n "${3:-}" ] &&
        workspaces | cut -f1-3 | grep -qxF -- "$(printf '%s\t%s\ttrue' "$2" "$3")"; then
        cast monitor workspace "$2" "$3"
    fi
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
        workspaces | awk -F '\t' '{ printf "Workspace: %s (%s) [%s]\n", $4, $2, $1 }'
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
"Workspace: "*)
    id="${choice##*\[}"
    id="${id%\]}"
    line="$(workspaces | awk -F '\t' -v id="$id" '$1 == id')"
    [ -n "$line" ] || exit 0
    if [ "$(printf '%s\n' "$line" | cut -f3)" = false ]; then
        # Bring it up, so the stream starts with it.
        case "$id" in
        -*) target="name:$(printf '%s\n' "$line" | cut -f4)" ;;
        *) target="$id" ;;
        esac
        hyprctl dispatch "hl.dsp.focus({ workspace = '$target' })" >/dev/null
        sleep 0.6
    fi
    cast monitor workspace "$id" "$(printf '%s\n' "$line" | cut -f2)"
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
