#!/bin/bash

source "$(dirname "$0")/choose-theme.sh"

list_apps() {
    {
        find /Applications /Applications/Utilities /System/Applications /System/Applications/Utilities ~/Applications \
            -maxdepth 1 -name '*.app' 2>/dev/null
        echo /System/Library/CoreServices/Finder.app
    } | sed -e 's|.*/||' -e 's|\.app$||' \
        | sort -u
}

app=$(list_apps | choose_themed -p "run")
[ -n "$app" ] && open -a "$app"
