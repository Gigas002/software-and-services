#!/usr/bin/env bash
# Helper: _workspace-guard.sh PID WORKSPACE_ID OUTPUT
# Freezes PID (waycast) while OUTPUT shows another workspace than WORKSPACE_ID on Hyprland:
# viewers keep the last picture. Not a privacy guarantee: a frame or two of the switch can
# still get through.
# Needs: hyprctl, jaq, socat.

pid="$1" ws="$2" output="$3"
settle_ms=600 # the switch animation, when the workspace comes back

exec 3< <(exec socat -U - "UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" 2>/dev/null)
socat=$!
trap 'kill "$socat" 2>/dev/null' EXIT

now_ms() { printf '%s' "$((${EPOCHREALTIME/[.,]/} / 1000))"; }

visible() {
    hyprctl monitors -j | jaq -e --arg o "$output" --argjson ws "$ws" \
        'any(.[]; .name == $o and .activeWorkspace.id == $ws and .specialWorkspace.name == "")' >/dev/null 2>&1
}

frozen=""
resume_at=""

update() {
    kill -STOP "$pid" 2>/dev/null || exit 0
    if ! visible; then
        frozen=1 resume_at=""
    elif [ -n "$frozen" ]; then
        resume_at="$(($(now_ms) + settle_ms))"
    else
        kill -CONT "$pid"
    fi
}

update
while kill -0 "$pid" 2>/dev/null; do
    timeout=2
    [ -n "$resume_at" ] && timeout=0.1
    if read -r -t "$timeout" event <&3; then
        case "$event" in
        workspace* | activespecial* | moveworkspace* | destroyworkspace* | monitor*) update ;;
        esac
    elif [ "$?" -le 128 ]; then
        # No more events: end the stream rather than show other workspaces.
        kill -KILL "$pid" 2>/dev/null
        exit 0
    fi
    if [ -n "$resume_at" ] && [ "$(now_ms)" -ge "$resume_at" ]; then
        frozen="" resume_at=""
        kill -CONT "$pid" 2>/dev/null
    fi
done
