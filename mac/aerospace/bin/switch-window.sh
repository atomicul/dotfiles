#!/bin/bash

source "$(dirname "$0")/choose-theme.sh"

aerospace=/opt/homebrew/bin/aerospace
windows=$("$aerospace" list-windows --all --format '%{window-id}|[%{workspace}] %{app-name}: %{window-title}')

index=$(cut -d'|' -f2- <<<"$windows" | choose_themed -i -p "window")
[ -n "$index" ] && [ "$index" -ge 0 ] || exit 0

window_id=$(sed -n "$((index + 1))p" <<<"$windows" | cut -d'|' -f1)
"$aerospace" focus --window-id "$window_id"
