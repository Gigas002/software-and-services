#!/usr/bin/env sh
# Helper: run tofi-rs in dmenu mode with a custom prompt text.
# tofi-rs 1.2.x configures prompt text via [prompt].text in the theme TOML
# rather than a CLI --prompt-text flag, so we clone the user's configured theme
# into a temporary file with the requested prompt text.

set -eu

prompt="${1:-}"

# The output that has focus, from the compositor: tofi doesn't look for it.
focused_output() {
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl monitors -j | jaq -r '.[] | select(.focused) | .name'
    elif [ -n "${NIRI_SOCKET:-}" ]; then
        niri msg --json focused-output | jaq -r '.name // empty'
    elif [ -n "${SWAYSOCK:-}" ]; then
        swaymsg -t get_outputs | jaq -r '.[] | select(.focused) | .name'
    fi
}

output="$(focused_output 2>/dev/null)" || output=""

if [ -z "$prompt" ]; then
    exec tofi --mode dmenu ${output:+--output "$output"}
fi

tofi_dir="${XDG_CONFIG_HOME:-$HOME/.config}/tofi"
tofi_cfg="$tofi_dir/config.toml"
base_theme=""

if [ -r "$tofi_cfg" ]; then
    theme_name="$(awk -F= '
        /^[[:space:]]*theme[[:space:]]*=/ {
            val = $2
            sub(/^[[:space:]]*"/, "", val)
            sub(/"[[:space:]]*(#.*)?$/, "", val)
            print val
            exit
        }
    ' "$tofi_cfg" 2>/dev/null || true)"

    if [ -n "$theme_name" ]; then
        case "$theme_name" in
            /*) base_theme="$theme_name" ;;
            *)  base_theme="$tofi_dir/themes/$theme_name" ;;
        esac
    fi
fi

# Sanitize prompt into a single-line TOML basic string.
escaped_prompt="$(printf '%s' "$prompt" | tr '\r\n\t' '   ' | sed 's/\\/\\\\/g; s/"/\\"/g')"

tmp_theme="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/xdp-gigas-tofi.XXXXXX.toml")"
trap 'rm -f "$tmp_theme"' EXIT INT TERM

if [ -n "$base_theme" ] && [ -r "$base_theme" ]; then
    PROMPT="$escaped_prompt" awk '
        BEGIN { prompt = ENVIRON["PROMPT"]; in_prompt = 0; replaced = 0 }
        /^[[:space:]]*\[prompt\][[:space:]]*$/ {
            in_prompt = 1
            print
            next
        }
        /^[[:space:]]*\[/ {
            if (in_prompt && !replaced) {
                printf "text = \"%s\"\n", prompt
                replaced = 1
            }
            in_prompt = 0
            print
            next
        }
        in_prompt && /^[[:space:]]*text[[:space:]]*=/ {
            printf "text = \"%s\"\n", prompt
            replaced = 1
            next
        }
        { print }
        END {
            if (!replaced) {
                if (!in_prompt) {
                    print ""
                    print "[prompt]"
                }
                printf "text = \"%s\"\n", prompt
            }
        }
    ' "$base_theme" > "$tmp_theme"
else
    printf '[prompt]\ntext = "%s"\n' "$escaped_prompt" > "$tmp_theme"
fi

status=0
tofi --mode dmenu --theme "$tmp_theme" ${output:+--output "$output"} || status=$?
exit "$status"
