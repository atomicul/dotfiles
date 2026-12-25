#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="dotlive"
iso_label="DOTLIVE_$(date +%Y%m%d)"
iso_publisher="atomicul <https://github.com/atomicul/dotfiles>"
iso_application="Dotfiles live USB"
iso_version="$(date +%Y.%m.%d)"
install_dir="arch"
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d"]="0:0:750"
  ["/etc/sudoers.d/wheel"]="0:0:440"
  ["/usr/local/bin/live-session"]="0:0:755"
  ["/opt/dotfiles/bin/"]="0:0:755"
)
