# Live USB

Builds `dotlive.iso`, a minimal Arch Linux with the Sway desktop, tmux, Neovim and
Chrome (with Vimium C) set up from this repository. It boots from a
[Ventoy](https://www.ventoy.net) stick and keeps changes between reboots.

Requires `podman`, `cryptsetup` and about 25 GB of free disk space. No root needed.

```bash
./build.sh <output-directory>
```

Copy the files from the output directory onto the `Ventoy` partition like this:

| File           | Location on the stick      |
| -------------- | -------------------------- |
| `dotlive.iso`  | `/dotlive.iso`             |
| `dotlive.dat`  | `/persistence/dotlive.dat` |
| `ventoy.json`  | `/ventoy/ventoy.json`      |

The persistence file is 8 GB; set `PERSISTENCE_MB` to change that. It is only created
if missing, and the script then asks for the passphrase that encrypts it.

## Good to know

- The user is `pijon` with the password `live`, logged in automatically. Change it
  with `passwd`.
- The persistence file is encrypted with LUKS. The passphrase is asked for at every boot,
  on the Programmer Dvorak layout, and cannot be recovered. The ISO is not encrypted.
- SSH keys are left out of the image.
- Each build keeps its changes in its own directory of the persistence file, so a
  new ISO starts fresh. The old files stay under `/run/archiso/cowspace`.
- The kernel boots from the ISO, so pacman ignores `linux`. Rebuild to upgrade it.
