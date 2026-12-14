#!/usr/bin/env bash

# Keep this selector aligned with THINKPAD_HOSTNAME in the Makefile.
# --profile is also used by i3 while parsing its config (no X11 side effects).
case "$(hostname)" in
  ThinkPad-E14-Gen3) profile=thinkpad ;;
  *) profile=main ;;
esac
if [[ ${1:-} == --profile ]]; then
  printf '%s\n' "$profile"
  exit 0
fi

# 既存のPolybarを終了
pkill -u "$(id -u)" -x polybar || true

# 終了するまで待機
while pgrep -u "$(id -u)" -x polybar >/dev/null; do
  sleep 0.2
done

# ログディレクトリを作成
mkdir -p ~/.cache/polybar

# Polybarを起動
polybar --reload "$profile" \
  >~/.cache/polybar/"$profile".log 2>&1 &
