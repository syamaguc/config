#!/usr/bin/env bash

# 既存のPolybarを終了
pkill -u "$(id -u)" -x polybar || true

# 終了するまで待機
while pgrep -u "$(id -u)" -x polybar >/dev/null; do
  sleep 0.2
done

# ログディレクトリを作成
mkdir -p ~/.cache/polybar

# Polybarを起動
polybar --reload main \
  >~/.cache/polybar/main.log 2>&1 &
