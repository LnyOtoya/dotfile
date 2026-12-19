#!/usr/bin/env bash
set -euo pipefail

recording=0

if pgrep -x wf-recorder >/dev/null 2>&1 ||
   pgrep -x obs >/dev/null 2>&1 ||
   pgrep -f '[g]pu-screen-recorder' >/dev/null 2>&1; then
    recording=1
fi

if (( recording )); then
    # 每秒切换一次圆点显示状态
    if (( $(date +%s) % 2 )); then
        dot="●"
    else
        dot=" "
    fi

    printf '{"text":"%s REC","class":"recording","tooltip":"Screen recording active"}\n' "$dot"
else
    printf '{"text":"","class":"idle","tooltip":""}\n'
fi
