#!/bin/bash

WORK=/home/builder
PROFILE=$WORK/profile
REPO=$WORK/repo

main () {
    set -e
    pacman -Syu --noconfirm --needed archiso base-devel git rust
    create_builder
    build_aur_packages tmux-sessionizer google-chrome
    prepare_profile
    as_builder mkarchiso -v -w "$WORK/work" -o "$WORK/out" "$PROFILE"
    cp "$WORK"/out/*.iso /out/dotlive.iso
}

# mkarchiso only works in a rootless container when it runs as a regular user
create_builder () {
    useradd --create-home builder
    chmod u+s /usr/bin/newuidmap /usr/bin/newgidmap
    echo 'builder:10000:55000' | tee /etc/subuid >/etc/subgid
}

as_builder () {
    runuser -u builder -- "$@"
}

build_aur_packages () {
    as_builder mkdir "$REPO"
    local package
    for package in "$@"; do
        as_builder git clone --depth 1 "https://aur.archlinux.org/$package.git" "$WORK/$package"
        (cd "$WORK/$package" && as_builder env PKGDEST="$REPO" OPTIONS=-debug makepkg --nodeps)
    done
    as_builder bash -c "repo-add $REPO/dotlive.db.tar.gz $REPO/*.pkg.tar.*"
}

prepare_profile () {
    cp -r /dotfiles/live-usb/profile "$PROFILE"

    cp /usr/share/archiso/configs/releng/pacman.conf "$PROFILE"
    cat <<END_OF_FILE >>"$PROFILE/pacman.conf"

[dotlive]
SigLevel = Optional TrustAll
Server = file://$REPO
END_OF_FILE

    mkdir -p "$PROFILE/airootfs/opt/dotfiles"
    tar -C /dotfiles --exclude=./.git --exclude=./.ssh --exclude=./live-usb -c . |
        tar -C "$PROFILE/airootfs/opt/dotfiles" -x

    chown -R builder: "$PROFILE"
}

main
