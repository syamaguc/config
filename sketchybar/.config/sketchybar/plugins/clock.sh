#!/bin/bash
source "$(dirname "$0")/common.sh"
sketchybar --set "$NAME" label="$(LC_ALL=C date '+%m/%d %a  %H:%M')"
