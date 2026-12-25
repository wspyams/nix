# Controls that are off by default

Each of these can lock you out or stop hardware from working, so no host has them on. They are options, set in
[`hosts/home/default.nix`](../../hosts/home/default.nix). What is on already is in the [README](README.md).

Turn on one at a time, and keep a root shell open (`sudo -i` in a spare terminal) until you have tested it.

## `hardening.usbguard`

A USB device plugged in after boot does nothing until you allow it. It stops a planted or swapped device while you are
away from a running machine.

- Risk: a keyboard that reconnects, after suspend or through a KVM switch, counts as plugged in.
- Before: with everything connected, save rules for what you own. The order matters, since the daemon starts blocking as
  soon as it is on:

  ```sh
  usbguard=$(nix build --no-link --print-out-paths nixpkgs#usbguard)/bin/usbguard
  sudo install -d -m 700 /var/lib/usbguard
  sudo "$usbguard" generate-policy | sudo tee /var/lib/usbguard/rules.conf >/dev/null
  ```

- Use: `usbguard list-devices --blocked`, then `usbguard allow-device <id>` (add `-p` to remember it).
- Recover: reboot. What is connected when the daemon starts works with or without a rule, and that includes the keyboard
  you typed the disk passphrase on. To turn it off, boot the previous generation.
- VM: a device connected at boot was allowed with no rule; one plugged in later was blocked until allowed by hand.

## `hardening.declarativeUsers`

Passwords come only from this repository, and root's is locked. A password set with `passwd`, by you or by an intruder,
lasts until the next switch or boot.

- Risk: **booting an older generation does not undo a lockout.** If `user-password.age` cannot be decrypted, or holds an
  old password, activation writes that into `/etc/shadow`, and an older generation keeps what it finds there.
- Before: check that the secret is the password you use now. This compares them without printing either:

  ```sh
  sudo sh -c '[ "$(cat /run/agenix/user-password)" = "$(getent shadow yamil | cut -d: -f2)" ] && echo same || echo DIFFERENT'
  ```

  Turn it on only after `same`. After the switch, test `sudo -k; sudo true` in a second terminal before closing the root
  shell.

- Recover: boot the [installer](../install.md#building-the-installer-iso) (`just iso`; it needs Secure Boot off in the firmware), then:

  ```sh
  cryptsetup open /dev/disk/by-partlabel/disk-nvme0n1-cryptroot cryptroot
  mount /dev/mapper/cryptroot /mnt
  mount /dev/disk/by-partlabel/disk-nvme0n1-ESP /mnt/boot
  nixos-enter --root /mnt -c 'passwd yamil'
  ```

  Then boot a generation from before the option was turned on, where the new password stays, and fix the secret. This
  path was read from the activation script, not rehearsed.

## `hardening.lockKernelModules`

No kernel module can be loaded after startup, not even by root, until the next boot.

- Risk: hardware or software whose module was not loaded yet does not work, without a clear error. The option loads the
  ones for USB storage, audio, controllers, webcams, removable filesystems, Docker and netfilter first.
- Before: use the machine for a day, then compare `lsmod` with the list in [`kernel.nix`](../../hardening/kernel.nix).
- Find what is missing: `sudo journalctl -k -b | grep -i module`, then add it to `boot.kernelModules`.
- Recover: reboot into the previous generation. `sudo modprobe` does not work while it is locked.
- VM: Docker, published ports and container networking worked, and `modprobe` was refused for root.

## `hardening.restrictIoUring`

Only processes with `CAP_SYS_ADMIN` may use io_uring, a frequent source of kernel privilege escalation bugs.

- Risk: programs without a fallback fail. Discord had it open when this was written, and databases built for it may
  refuse to start.
- Try it without a rebuild: `sudo sysctl kernel.io_uring_disabled=1`, and restart Discord, Fresnel and your games.
- Recover: `sudo sysctl kernel.io_uring_disabled=0`. No reboot needed.
- VM: Bun file and network access and Chromium worked.
