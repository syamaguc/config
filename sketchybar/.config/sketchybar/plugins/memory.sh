#!/bin/bash
source "$(dirname "$0")/common.sh"
# Approximate occupied RAM: active + wired + compressor physical pages.
# This intentionally excludes inactive/purgeable caches and is not memory pressure.
total="$(sysctl -n hw.memsize 2>/dev/null)"
value="$(LC_ALL=C vm_stat 2>/dev/null | awk -v total="$total" '
  /page size of/ {for(i=1;i<=NF;i++) if($i=="of") page=$(i+1)}
  /^Pages active:|^Pages wired down:|^Pages occupied by compressor:/ {n=$NF; sub(/\.$/,"",n); pages+=n}
  END {if(page>0 && total>0) {p=pages*page/total*100; if(p>100)p=100; printf "%.0f%%",p}}
')"
sketchybar --set "$NAME" label="${value:-N/A}"
