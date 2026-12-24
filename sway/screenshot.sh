#!/bin/sh
# Copy a screenshot to the clipboard: screenshot.sh full|window|area
case "$1" in
  full) grim - ;;
  window)
    geometry=$(swaymsg -t get_tree | jq -r 'first(.. | select(.focused? == true and .pid?)) | .rect | "\(.x),\(.y) \(.width)x\(.height)"')
    [ -n "$geometry" ] || exit 1
    grim -g "$geometry" - ;;
  area)
    geometry=$(slurp) || exit 1
    grim -g "$geometry" - ;;
  *) echo "usage: $0 full|window|area" >&2; exit 2 ;;
esac | wl-copy -t image/png
