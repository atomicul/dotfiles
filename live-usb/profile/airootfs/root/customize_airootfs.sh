#!/bin/bash

LIVE_USER=pijon
DOTFILES=/opt/dotfiles

main () {
    set -e
    configure_system
    install_nvim
    echo "$LIVE_USER ALL=(ALL:ALL) NOPASSWD: ALL" >/etc/sudoers.d/zz-build
    as_user "$(declare -f configure_home configure_nvim configure_chrome); set -e; cd $DOTFILES; configure_home; configure_nvim; configure_chrome"
    rm -rf /etc/sudoers.d/zz-build "$DOTFILES" /root/setup-vimium.mjs "/home/$LIVE_USER"/.{cache,npm}
}

as_user () {
    chmod 755 /root
    runuser -u "$LIVE_USER" -- env HOME="/home/$LIVE_USER" USER="$LIVE_USER" bash -c "$1"
    chmod 750 /root
}

# The kernel boots from the ISO, so upgrading its modules would break the next boot
configure_system () {
    sed -i 's/^#IgnorePkg.*/IgnorePkg = linux/' /etc/pacman.conf
    dconf update
    systemctl enable NetworkManager systemd-timesyncd pacman-init
}

install_nvim () {
    local version
    version=$(cat "$DOTFILES/nvim/neovim-version")
    curl -fL "https://github.com/neovim/neovim/releases/download/v$version/nvim-linux-x86_64.tar.gz" | tar -xz -C /opt
    mv /opt/nvim-linux-x86_64/lib/nvim/parser /opt/nvim-linux-x86_64/lib/nvim/_parser
    ln -s /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
}

configure_home () {
    mkdir -p ~/.config/xdg-desktop-portal ~/.config/xfce4/xfconf/xfce-perchannel-xml
    cp -r sway swaylock i3status rofi ~/.config
    chmod +x ~/.config/sway/*.sh
    touch ~/.config/sway/outputs.conf
    sed -i '/^exec gimp$/d' ~/.config/sway/config
    cp xdg-desktop-portal/sway-portals.conf ~/.config/xdg-desktop-portal
    cp xfce4/xfce4-terminal.xml ~/.config/xfce4/xfconf/xfce-perchannel-xml
    cp .gitconfig ~

    git clone --depth 1 https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
    bash bin/tmux.sh configure
    ~/.tmux/plugins/tpm/bin/install_plugins
}

configure_nvim () {
    bash bin/nvim.sh configure
    nvim --headless '+Lazy! restore' +qa
    nvim --headless '+lua require("nvim-treesitter.install").ensure_installed_sync(require("nvim-treesitter.configs").get_ensure_installed_parsers())' +qa
    nvim --headless '+MasonInstall lua-language-server pyright typescript-language-server clangd' +qa
}

configure_chrome () {
    echo '--password-store=basic' >~/.config/chrome-flags.conf
    node /root/setup-vimium.mjs vimium_c.json ~/.config/google-chrome
}

main
