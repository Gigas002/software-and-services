#!/usr/bin/env sh
# AccessDialog permission prompt script using tofi-rs (dmenu mode).

set -eu

if [ "${XDP_GIGAS_DEBUG:-0}" = "1" ]; then
    set -x
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
out="${XDP_GIGAS_OUT:?XDP_GIGAS_OUT is required}"
grant_label="${XDP_GIGAS_GRANT_LABEL:-Grant}"
deny_label="${XDP_GIGAS_DENY_LABEL:-Deny}"

if [ -n "${XDP_GIGAS_TITLE:-}" ]; then
    prompt="$XDP_GIGAS_TITLE"
elif [ -n "${XDP_GIGAS_APP_ID:-}" ]; then
    prompt="Allow $XDP_GIGAS_APP_ID?"
else
    prompt="Allow access?"
fi

if [ -n "${XDP_GIGAS_SUBTITLE:-}" ]; then
    prompt="$prompt — $XDP_GIGAS_SUBTITLE"
fi

choice="$(printf '%s\n%s\n' "$grant_label" "$deny_label" \
    | "$script_dir/_tofi-dmenu.sh" "$prompt: ")" || choice=""

if [ "$choice" = "$grant_label" ]; then
    printf 'grant\n' > "$out"
else
    printf 'deny\n' > "$out"
fi
