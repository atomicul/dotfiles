#!/bin/bash

LIVE_USB=$(dirname "$(realpath "$0")")
DOTFILES=$(dirname "$LIVE_USB")
PERSISTENCE_MB="${PERSISTENCE_MB:-8192}"

main () {
    if [ $# -ne 1 ]; then
        echo "Usage: $0 <output-directory>" >&2
        exit 1
    fi

    set -e
    mkdir -p "$1"
    OUT=$(realpath "$1")
    build_iso
    [ -e "$OUT/dotlive.dat" ] || create_persistence_file
    cp "$LIVE_USB/ventoy.json" "$OUT"
    print_install_instructions
}

build_iso () {
    podman run --rm --pull=newer --privileged \
        -v "$DOTFILES:/dotfiles:ro" \
        -v "$OUT:/out" \
        -v dotlive-pacman-cache:/var/cache/pacman/pkg \
        docker.io/library/archlinux:latest /dotfiles/live-usb/container-build.sh
}

# Ventoy maps the file by its disk blocks, so it must not be sparse
create_persistence_file () {
    echo "Choose the passphrase for the persistence file"
    fallocate -l "${PERSISTENCE_MB}M" "$OUT/dotlive.dat.new"
    cryptsetup luksFormat --batch-mode --verify-passphrase --type luks2 --label vtoycow \
        --pbkdf-memory 524288 "$OUT/dotlive.dat.new"
    mv "$OUT/dotlive.dat.new" "$OUT/dotlive.dat"
}

print_install_instructions () {
    cat <<END_OF_FILE

Built in $OUT. Copy the files onto the Ventoy partition of the stick:
  dotlive.iso  ->  /dotlive.iso
  dotlive.dat  ->  /persistence/dotlive.dat
  ventoy.json  ->  /ventoy/ventoy.json

To update an existing stick, copy only dotlive.iso: replacing dotlive.dat erases its saved files.
END_OF_FILE
}

main "$@"
