# Bootstrapping a New Host

Guide for adding a new NixOS host to this flake and installing it remotely with Disko and `nixos-anywhere`.

## 1. Scaffold the Host and User

1. **Create the user aspect** (if adding a new user) at `modules/users/<user>.nix`:
   - Include `den.batteries.primary-user` for normal desktop/admin accounts (`wheel`, `networkmanager`).
   - Set `user.initialPassword` (`description`, `zsh` login shell, and `NH_FLAKE`/`NH_OS_FLAKE` are wired automatically by `modules/core/defaults.nix`).
2. **Create the host directory** under `modules/hosts/<host>/`:
   - `default.nix`: declare `den.hosts.<system>.<host>.users.<user>` and `den.aspects.<host>`, include `profile-base` plus any desktop/hardware aspects, and import `inputs.disko.nixosModules.disko`, `./disko.nix`, and `./hardware.nix`.
   - `disko.nix`: start with a placeholder `/dev/disk/by-id/REPLACE-ME` until you inspect the target disk.
   - `hardware.nix`: start with `(modulesPath + "/installer/scan/not-detected.nix")` and `nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";`.
   - Register `./<host>` in `modules/hosts/default.nix`.
3. **Avoid copying desktop-specific hardware aspects blindly**:
   - `amd-cpu` enables `ryzen-smu` (Ryzen only, not older Family 15h APUs).
   - `amd-gpu` enables `lact` and `hardware.amdgpu.overdrive`.
4. **Stage, format, and check evaluation** (git flakes ignore untracked files):
   ```sh
   git add -N modules/users/<user>.nix modules/hosts/<host>/
   nix fmt
   nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath
   nix eval .#nixosConfigurations.<host>.config.system.build.diskoScript.drvPath
   ```

## 2. Boot the Target and Open Root SSH

### Recommended: NixOS Minimal ISO (works over Wi-Fi)

Boot the target into a NixOS minimal installer ISO (e.g. from a Ventoy USB). Because the target is already running NixOS, `nixos-anywhere` skips `kexec` and keeps Wi-Fi alive for the entire install.

The ISO already runs `sshd` (`PermitRootLogin = "yes"`) and `NetworkManager`, but `root` has an empty password until you set one:

```sh
# On the target TTY
nmtui          # Connect to Wi-Fi (skip if using Ethernet)
ip -br a       # Note the LAN IP
sudo passwd    # Set a temporary root password
```

From the builder machine (e.g. `loki`):

```sh
ssh-keygen -R <target-ip>     # If this IP was used by another OS earlier
ssh-copy-id root@<target-ip>
```

### Alternative: Ubuntu or Other Linux Live ISO (Ethernet only)

`nixos-anywhere` can kexec from another Linux distro, **but only over router Ethernet** — kexec drops Wi-Fi (no credentials in the RAM image) and phone USB tethering (separate NAT subnet + USB bus reset).

```sh
# On an Ubuntu live ISO (defaults to PermitRootLogin prohibit-password, so key auth works)
sudo apt update && sudo apt install -y openssh-server
sudo systemctl enable --now ssh
# Copy your key via normal user or curl https://github.com/<user>.keys into /root/.ssh/authorized_keys
```

## 3. Inspect Hardware and Finalize Host Files

Gather hardware and disk details over SSH:

```sh
ssh root@<target-ip> '
  for f in sys_vendor product_name product_version board_name; do
    [ -r "/sys/class/dmi/id/$f" ] && echo "$f: $(cat /sys/class/dmi/id/$f)"
  done
  [ -d /sys/firmware/efi ] && echo "UEFI" || echo "BIOS"
  lscpu | grep -E "Architecture|Vendor ID|Model name|CPU\(s\)|Core|Thread"
  free -h
  lsblk -o NAME,SIZE,TYPE,FSTYPE,TRAN,MODEL,MOUNTPOINTS
  ls -l /dev/disk/by-id/
  blkid
  lspci -nnk
  lsusb
  efibootmgr -v
'
```

Update the host files from what you found:

- `modules/hosts/<host>/disko.nix`: set the stable `/dev/disk/by-id/...` device, ESP (`1G` FAT32 at `/boot` for Limine), swap (if desired), and Btrfs root/subvolumes.
- `modules/hosts/<host>/hardware.nix`: set `boot.initrd.availableKernelModules`, `boot.kernelModules` (`kvm-amd` / `kvm-intel`), and CPU microcode (`hardware.cpu.<vendor>.updateMicrocode`).
- `modules/hosts/<host>/default.nix`: tune `local.iets.settings.workers` for the host's CPU/RAM, enable `bluetooth` / `zramSwap` / power rules as needed, and set `boot.loader.limine.efiInstallAsRemovable = true;` on UEFI firmware known to drop custom NVRAM entries (e.g. Acer InsydeH2O).

Format, re-verify evaluation, commit, and push before installing.

## 4. Wipe and Install with `nixos-anywhere`

If the disk has leftover signatures (such as old Windows partitions or stale ZFS labels), wipe them first so Disko starts clean:

```sh
ssh root@<target-ip> 'wipefs -af /dev/sda* && blockdev --rereadpt /dev/sda && lsblk /dev/sda'
```

Run `nixos-anywhere` with `--phases disko,install` (skips `kexec` on the NixOS ISO and stops before reboot so `/mnt` stays mounted):

```sh
nix run github:nix-community/nixos-anywhere -- \
  --flake .#<host> \
  --phases disko,install \
  --target-host root@<target-ip>
```

### Copy SSH Keys Without Committing Them

While `/mnt` is still mounted, install your public key(s) directly for `<user>`:

```sh
cat ~/.ssh/nixoskey.pub | ssh root@<target-ip> '
  set -euo pipefail
  uid=$(awk -F: "\$1==\"<user>\"{print \$3}" /mnt/etc/passwd)
  gid=$(awk -F: "\$1==\"<user>\"{print \$4}" /mnt/etc/passwd)
  install -d -m 0700 -o "$uid" -g "$gid" /mnt/home/<user> /mnt/home/<user>/.ssh
  cat > /mnt/home/<user>/.ssh/authorized_keys
  chown "$uid:$gid" /mnt/home/<user>/.ssh/authorized_keys
  chmod 0600 /mnt/home/<user>/.ssh/authorized_keys
'
```

Verify bootloader files and EFI entries, unmount cleanly, and reboot:

```sh
ssh root@<target-ip> 'find /mnt/boot -maxdepth 3 && efibootmgr -v'
ssh root@<target-ip> 'sync && umount -R /mnt && swapoff -a && systemctl reboot'
ssh-keygen -R <target-ip>
```

## 5. First Boot & Gotchas

- **UEFI says "No Bootable Device"** (common on Acer InsydeH2O):
  - Ensure `boot.loader.limine.efiInstallAsRemovable = true;` is set in `modules/hosts/<host>/default.nix`.
  - To fix an already-installed system without reinstalling, boot the NixOS ISO and copy Limine to the UEFI fallback path:
    ```sh
    sudo mount /dev/disk/by-partlabel/disk-main-ESP /mnt \
      && sudo mkdir -p /mnt/EFI/BOOT \
      && sudo cp /mnt/efi/limine/BOOTX64.EFI /mnt/EFI/BOOT/BOOTX64.EFI \
      && sudo umount /mnt && reboot
    ```
- **First login**: Log in with the configured `initialPassword`, change it immediately with `passwd`, and connect to Wi-Fi (live-ISO Wi-Fi credentials are not persisted).
- **Future updates**: Switch either from a local clone at `~/config` (`nh os switch`) or directly from GitHub:
  ```sh
  nh os switch github:higgs-porter-bridges/qpid --hostname <host>
  ```
