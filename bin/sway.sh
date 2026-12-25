#!/bin/bash

SWAY_PREFIX="${SWAY_PREFIX:-$HOME/.local/opt/sway}"

main () {
    if [ $# -eq 0 ]; then
        install && configure && exit 0
    elif [ $# -eq 1 ]; then
        if [ "$1" = "install" ]; then
            install && exit 0
        elif [ "$1" = "configure" ]; then
            configure && exit 0
        fi
    fi

    1>&2 echo "USAGE: $0 [install | configure]"
    exit 1
}

install () {
    echo 'Installing a NerdFont...'
    sleep 2
    mkdir -p /tmp/roboto-mono
    sudo mkdir -p /usr/local/share/fonts/RobotoMono
    wget "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.3.0/RobotoMono.zip" -O /tmp/roboto-mono/RobotoMono.zip
    sudo unzip /tmp/roboto-mono/RobotoMono.zip -d /usr/local/share/fonts/RobotoMono

    echo 'Installing Sway tools...'
    sleep 2
    sudo apt-get install -y swaybg swaylock swayidle grim slurp wl-clipboard gammastep \
        xdg-desktop-portal-wlr xdg-desktop-portal-gtk xwayland i3status rofi playerctl \
        dex jq network-manager-gnome adw-gtk3

    echo 'Building Sway...'
    sleep 2
    sudo apt-get install -y git gcc g++ meson ninja-build pkg-config bison scdoc hwdata \
        glslang-tools wayland-protocols libwayland-dev libdrm-dev libgbm-dev libegl-dev \
        libgles-dev libvulkan-dev libudev-dev libseat-dev libsystemd-dev libevdev-dev \
        libmtdev-dev libwacom-dev libgudev-1.0-dev liblcms2-dev libjson-c-dev \
        libpcre2-dev libcairo2-dev libpango1.0-dev libgdk-pixbuf-2.0-dev libffi-dev \
        libexpat1-dev libxml2-dev libxcb1-dev libxcb-composite0-dev libxcb-ewmh-dev \
        libxcb-icccm4-dev libxcb-render0-dev libxcb-res0-dev libxcb-xfixes0-dev
    build_sway || return 1

    echo 'Installing the login screen session...'
    sleep 2
    install_session
    install_greeter_keyboard
}

# The packaged Sway lacks explicit sync, which NVIDIA cards need, so it is built here
# together with the libraries that are too old in Ubuntu 24.04
build_sway () (
    build_dir=$(mktemp -d) || exit 1
    trap 'rm -rf "$build_dir"' EXIT
    cd "$build_dir" || exit 1

    export PKG_CONFIG_PATH="$SWAY_PREFIX/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
    export LDFLAGS="-Wl,-rpath,$SWAY_PREFIX/lib"

    fetch pixman-0.46.4 https://gitlab.freedesktop.org/pixman/pixman.git pixman &&
    build pixman -Dtests=disabled -Ddemos=disabled &&
    fetch xkbcommon-1.12.4 https://github.com/xkbcommon/libxkbcommon.git libxkbcommon &&
    build libxkbcommon -Denable-docs=false -Denable-x11=false -Denable-tools=false \
        -Denable-xkbregistry=false -Dxkb-config-root=/usr/share/X11/xkb &&
    fetch 0.4.0 https://gitlab.freedesktop.org/emersion/libdisplay-info.git libdisplay-info &&
    build libdisplay-info &&
    fetch v0.5.0 https://gitlab.freedesktop.org/emersion/libliftoff.git libliftoff &&
    build libliftoff &&
    fetch 1.29.2 https://gitlab.freedesktop.org/libinput/libinput.git libinput &&
    build libinput -Dtests=false -Ddocumentation=false -Ddebug-gui=false \
        -Dudev-dir="$SWAY_PREFIX/lib/udev" &&
    fetch 1.12 https://github.com/swaywm/sway.git sway &&
    fetch 0.20.3 https://gitlab.freedesktop.org/wlroots/wlroots.git sway/subprojects/wlroots &&
    build sway --sysconfdir="$SWAY_PREFIX/etc" -Dwerror=false -Dtray=enabled \
        -Dwlroots:werror=false -Dwlroots:renderers=gles2,vulkan \
        -Dwlroots:backends=drm,libinput -Dwlroots:xwayland=enabled \
        -Dwlroots:session=enabled -Dwlroots:color-management=enabled
)

fetch () {
    git -c advice.detachedHead=false clone -q --depth 1 -b "$1" "$2" "$3"
}

build () {
    local source=$1
    shift
    meson setup "$source/build" "$source" --prefix="$SWAY_PREFIX" --libdir=lib \
        --buildtype=release "$@" &&
        ninja -C "$source/build" install
}

install_session () {
    sudo mkdir -p /usr/share/wayland-sessions
    sudo tee /usr/share/wayland-sessions/sway-local.desktop >/dev/null <<END_OF_FILE
[Desktop Entry]
Name=Sway
Comment=i3-compatible Wayland compositor
Exec=$HOME/.config/sway/start-sway.sh
Type=Application
DesktopNames=sway
END_OF_FILE
}

# The COSMIC login screen ignores /etc/default/keyboard
install_greeter_keyboard () {
    local dir=/usr/share/cosmic/com.system76.CosmicComp/v1
    sudo mkdir -p "$dir"
    sudo tee "$dir/xkb_config" >/dev/null <<'END_OF_FILE'
(
    rules: "",
    model: "pc105",
    layout: "us",
    variant: "dvp",
    options: Some("ctrl:nocaps,altwin:swap_alt_win"),
    repeat_delay: 600,
    repeat_rate: 25,
)
END_OF_FILE
}

configure () {
    cd "$(dirname "$0")/.." || exit 1

    echo "Copying Sway config files..."
    sleep 2

    mkdir -p "$HOME/.config/sway"
    cp ./sway/*.sh ./sway/background* "$HOME/.config/sway"
    touch "$HOME/.config/sway/outputs.conf"

    readarray -t monitors < <(connected_monitors)
    configure_monitors "${monitors[@]}" <./sway/config >"$HOME/.config/sway/config"

    mkdir -p "$HOME/.config/swaylock"
    cp ./swaylock/config "$HOME/.config/swaylock"

    mkdir -p "$HOME/.config/xdg-desktop-portal"
    cp ./xdg-desktop-portal/sway-portals.conf "$HOME/.config/xdg-desktop-portal"

    mkdir -p "$HOME/.config/i3status"
    cp ./i3status/config "$HOME/.config/i3status"

    mkdir -p "$HOME/.config/rofi"
    cp ./rofi/config.rasi "$HOME/.config/rofi"

    mkdir -p "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"
    cp ./xfce4/xfce4-terminal.xml "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"

    gsettings set org.gnome.desktop.interface color-scheme prefer-dark
    gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
}

# Prints connector names such as DP-6, the widest monitor first
connected_monitors () {
    local connector
    for connector in /sys/class/drm/card*-*; do
        if [ "$(cat "$connector/status")" = "connected" ]; then
            echo "$(head -n 1 "$connector/modes") ${connector##*/card?-}"
        fi
    done | sort -rn | awk '{ print $2 }'
}

configure_monitors () {
    local primary=$1 secondary=$2
    if [ -z "$primary" ]; then
        cat
    elif [ -z "$secondary" ]; then
        sed -E "s/^(set \\\$primary-monitor ).*/\1\"$primary\"/; /\\\$secondary-monitor/d"
    else
        sed -E "s/^(set \\\$primary-monitor ).*/\1\"$primary\"/; s/^(set \\\$secondary-monitor ).*/\1\"$secondary\"/"
    fi
}

main "${@}"
