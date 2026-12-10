#!/usr/bin/env bash
# ranger preview exit codes: 1=no preview, 2=plain text, 5=cache by dimensions.
# No X11 overlay, no GNU-specific stat; optional tools fail gracefully.
set -u
file_path=$1
width=$2
height=$3
ext=${file_path##*.}
ext=$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')
has() { command -v "$1" >/dev/null 2>&1; }
case "$ext" in
  pdf)
    if has pdftotext; then pdftotext -l 5 -nopgbrk -q "$file_path" - 2>/dev/null && exit 5; fi ;;
  zip)
    if has unzip; then unzip -l "$file_path" 2>/dev/null && exit 5; fi ;;
  tar|tgz|gz|bz2|xz)
    if has tar; then tar -tf "$file_path" 2>/dev/null && exit 5; fi ;;
  7z)
    if has 7z; then 7z l "$file_path" 2>/dev/null && exit 5; fi ;;
esac
mime=$(file -b --mime-type "$file_path" 2>/dev/null) || exit 1
case "$mime" in
  image/*)
    if has chafa; then
      chafa --format=symbols --size="${width}x${height}" "$file_path" 2>/dev/null && exit 5
    fi
    if has magick; then magick identify -ping "$file_path" 2>/dev/null && exit 5; fi
    if has identify; then identify -ping "$file_path" 2>/dev/null && exit 5; fi ;;
  text/*|application/json|application/xml|application/javascript|application/x-shellscript|inode/x-empty)
    bytes=$(wc -c < "$file_path" 2>/dev/null) || exit 2
    if [[ $bytes -le 262144 ]] && has bat; then
      bat --color=always --style=plain --paging=never -- "$file_path" 2>/dev/null && exit 5
    fi
    exit 2 ;;
esac
file -b "$file_path" 2>/dev/null && exit 5
exit 1
