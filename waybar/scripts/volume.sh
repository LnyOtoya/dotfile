
#!/usr/bin/env bash
set -euo pipefail

# Get current default output device
sink_name="$(
  wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null |
  awk -F '"' '/node.description = / {print $2; exit}'
)"

case "$sink_name" in
  *Meizu*) device="DAC" ;;
  *Navi*|*HDMI*) device="HDMI" ;;
  *Starship*|*Matisse*) device="AMD" ;;
  *) device="Audio" ;;
esac

# Get volume
raw="$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)"
if [[ -z "$raw" ]]; then
  printf '{"text":"%s [ unavailable ]","tooltip":"WirePlumber unavailable"}\n' "$device"
  exit 0
fi

vol="$(awk '{for(i=1;i<=NF;i++) if($i=="Volume:"){print $(i+1); exit}}' <<< "$raw")"
muted=0
grep -q 'MUTED' <<< "$raw" && muted=1

percent="$(awk -v v="$vol" 'BEGIN {p=int(v*100+0.5); if(p<0)p=0; if(p>150)p=150; print p}')"

# Read Matugen colors
palette="$HOME/.config/matugen/generated/colors.css"

primary="$(sed -n 's/^@define-color primary[[:space:]]\+#\([[:xdigit:]]\{6\}\);/\1/p' "$palette" 2>/dev/null | head -n1 || true)"
surface_container="$(sed -n 's/^@define-color surface_container[[:space:]]\+#\([[:xdigit:]]\{6\}\);/\1/p' "$palette" 2>/dev/null | head -n1 || true)"

primary="${primary:-a4c9fe}"
surface_container="${surface_container:-1d2024}"

# Build volume meter
blocks=16
filled="$(awk -v p="$percent" -v n="$blocks" 'BEGIN {f=int(p*n/100+0.5); if(f<0)f=0; if(f>n)f=n; print f}')"

printf -v bar '%*s' "$filled" ''
bar="${bar// /█}"

printf -v empty '%*s' "$((blocks-filled))" ''
empty="${empty// /░}"

meter="<span foreground='#${primary}'>${bar}</span><span foreground='#${surface_container}'>${empty}</span>"

# Build Waybar text and tooltip
if (( muted )); then
  text="${device} VOL [${meter}] MUTED"
  tooltip="${sink_name:-Unknown device} · Muted · ${percent}%"
else
  text="${device} VOL [${meter}] ${percent}%"
  tooltip="${sink_name:-Unknown device} · Volume: ${percent}%"
fi

# Escape JSON
text="${text//\\/\\\\}"
text="${text//\"/\\\"}"
tooltip="${tooltip//\\/\\\\}"
tooltip="${tooltip//\"/\\\"}"

printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' \
  "$text" "$tooltip" "$([[ $muted -eq 1 ]] && echo muted || echo normal)"
