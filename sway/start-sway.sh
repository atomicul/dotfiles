#!/bin/sh
# Login entry point for the Sway build in ~/.local/opt/sway
export PATH="$HOME/.local/opt/sway/bin:$PATH:/usr/games"
export XDG_CURRENT_DESKTOP=sway XDG_SESSION_TYPE=wayland

# No IBus: Sway handles the keyboard layout itself. im-config sets these at login,
# and IM_CONFIG_PHASE is what makes its autostart entry launch ibus-daemon.
unset GTK_IM_MODULE QT_IM_MODULE CLUTTER_IM_MODULE SDL_IM_MODULE XMODIFIERS IM_CONFIG_PHASE

# Render on the NVIDIA card rather than the AMD integrated GPU
nvidia=$(readlink -f /dev/dri/by-path/pci-0000:01:00.0-card)
[ -c "$nvidia" ] && export WLR_DRM_DEVICES="$nvidia"

export WLR_RENDERER=vulkan

mkdir -p "$HOME/.local/state"
sway --unsupported-gpu > "$HOME/.local/state/sway.log" 2>&1
status=$?

# Do not leave Wayland settings behind for a later i3 session
systemctl --user unset-environment WAYLAND_DISPLAY SWAYSOCK
exit $status
