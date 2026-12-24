#!/bin/sh
# Rofi's own window mode cannot see native Wayland windows, so ask Sway instead.
windows=$(swaymsg -t get_tree | jq -r '
  .. | select(.type? == "workspace") | .name as $ws
  | .. | select(.pid? and .name?)
  | "\(.id)\t\($ws)  \(.app_id // .window_properties.class // "?")  \(.name | gsub("[\t\n]"; " "))"')
[ -n "$windows" ] || exit 0
index=$(printf '%s\n' "$windows" | cut -f2- | rofi -dmenu -i -p window -format i)
[ -n "$index" ] && [ "$index" -ge 0 ] || exit 0
id=$(printf '%s\n' "$windows" | sed -n "$((index + 1))p" | cut -f1)
swaymsg "[con_id=$id] focus"
