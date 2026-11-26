#!/bin/bash

aerospace=/opt/homebrew/bin/aerospace

first_window_of() {
    "$aerospace" list-windows --monitor all --app-bundle-id "$1" --format '%{window-id}' | head -1
}

wait_for_window() {
    local window_id
    for _ in $(seq 50); do
        window_id=$(first_window_of "$1")
        [ -n "$window_id" ] && echo "$window_id" && return 0
        sleep 0.2
    done
    return 1
}

open -g -a "Google Chrome"
open -a iTerm

window_id=$(wait_for_window com.googlecode.iterm2) || exit 0
"$aerospace" fullscreen on --no-outer-gaps --window-id "$window_id"
wait_for_window com.google.Chrome >/dev/null
"$aerospace" focus --window-id "$window_id"
