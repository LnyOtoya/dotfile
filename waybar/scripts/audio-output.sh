#!/usr/bin/env bash
set -euo pipefail

# Read available PipeWire output devices.
mapfile -t sinks < <(
    wpctl status | awk '
        /Sinks:/ { inside=1; next }
        /Sources:/ { inside=0 }

        inside {
            line=$0

            # Match sink entries, including the Unicode tree prefix.
            if (line !~ /│[[:space:]]*\*?[[:space:]]*[0-9]+\./)
                next

            sub(/^.*│[[:space:]]*/, "", line)

            is_default=(line ~ /^\*/)
            sub(/^\*[[:space:]]*/, "", line)

            id=line
            sub(/\..*$/, "", id)

            name=line
            sub(/^[0-9]+\.[[:space:]]*/, "", name)
            sub(/[[:space:]]+\[vol:.*$/, "", name)

            marker=is_default ? "[DEFAULT] " : ""
            printf "%s %s%s\n", id, marker, name
        }
    '
)

if ((${#sinks[@]} == 0)); then
    notify-send "Audio" "没有找到可用的输出设备"
    exit 1
fi

choice="$(
    printf '%s\n' "${sinks[@]}" |
        fuzzel --dmenu \
            --prompt='AUDIO > ' \
            --width=60
)"

[[ -n "$choice" ]] || exit 0

id="${choice%% *}"

wpctl set-default "$id"

notify-send "Audio" "默认输出设备已切换"
