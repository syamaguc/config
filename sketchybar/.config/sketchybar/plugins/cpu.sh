#!/bin/bash
source "$(dirname "$0")/common.sh"
# Use second sample for an interval measurement rather than since boot.
value="$(LC_ALL=C top -l 2 -n 0 -s 1 2>/dev/null | awk '/CPU usage:/ {for(i=1;i<=NF;i++) if($i=="idle") {v=$(i-1); sub(/%/,"",v); n=100-v; seen=1}} END {if(seen) printf "%.0f%%",n}')"
sketchybar --set "$NAME" label="${value:-N/A}"
