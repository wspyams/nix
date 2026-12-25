# Installing

From nothing to a running desktop. The server has its own ISO: see `~/nix-secrets/docs/cloud.md`.

You need this repo's installer ISO, a GitHub account that can read `nix-secrets`, `nur-packages` and Fresnel, and the personal age key on a USB drive.
The whole way has not been tried yet.

## Building the installer ISO

[`nixos-installer/home.nix`](../nixos-installer/home.nix) is the stock minimal NixOS installer with this repo at `/iso/nixos-config`, a root console, and
[`disko`](https://github.com/nix-community/disko), `gh` and `sbctl`.

- **GitHub Actions**: run the [`build-installer-iso`](../.github/workflows/build-iso.yml) workflow by hand; it also
  runs when the installer or its disk layout changes. The ISO is an artifact of
  the run for 7 days.
- **Any Nix machine**:

  ```bash
  just iso            # or: nix build ./nixos-installer. The server's: just iso cloud
  cp result/iso/*.iso /wherever
  ```

Flash it to a USB stick (dd, balenaEtcher, Ventoy, …) and boot in UEFI mode.

## First install

Boot the ISO in UEFI mode. It opens a root console. Then, one step at a time:

1. Log in to GitHub, for the private repos:

   ```sh
   gh auth login --hostname github.com --git-protocol https && gh auth setup-git
   ```

2. Check with `lsblk` that `/dev/nvme0n1` is the disk to use. **This erases it**, after asking, and lets you choose the disk's passphrase:

   ```sh
   disko --mode destroy,format,mount /iso/nixos-config/hosts/home/disko.nix
   ```

3. Put the personal age key in place. Without it the login password cannot be decrypted, and nobody can log in:

   ```sh
   mkdir -p /usb && mount /dev/disk/by-label/<label> /usb
   install -D -m 0600 /usb/<path>/key.txt /mnt/etc/agenix/key.txt
   umount /usb
   ```

4. Make the Secure Boot keys. The boot loader is signed with them during the installation:

   ```sh
   sbctl create-keys && mkdir -p /mnt/var/lib && cp -a /var/lib/sbctl /mnt/var/lib/
   ```

5. Install, and restart:

   ```sh
   nixos-install --flake /iso/nixos-config#home --no-root-password && reboot
   ```

Log in as `yamil` with the usual password. Then [enroll the Secure Boot keys](#secure-boot-lanzaboote), [join the tailnet](#tailscale-headscale), and
follow `~/nix-secrets/docs/backup.md` for the rest.

## Secure Boot (lanzaboote)

[`boot.nix`](../modules/desktop/system/boot.nix) enables **[lanzaboote](https://github.com/nix-community/lanzaboote)**, which signs the boot
artifacts with the keys in `/var/lib/sbctl`. The installation above has made them.

Put the firmware into **Setup Mode** (ThinkPads: Security → Secure
Boot → Reset to Setup Mode; Framework: delete PK/KEK/DB entries; ASUS:
erase the Platform Key) and enroll:

```bash
sudo sbctl enroll-keys --microsoft
sudo sbctl verify               # everything signed ✓
reboot
```

After rebooting, `bootctl status` should report `Secure Boot: enabled (user)`.

Enrolling keys again drops the one that Easy Anti-Cheat needs: [modules/eac](../modules/eac/README.md) says how to put it back.

## Tailscale (Headscale)

[`tailscale.nix`](../modules/desktop/networking/tailscale.nix) runs [tailscaled](https://tailscale.com) from first boot, with the firewall closed (outbound only). It lists
the flags for `https://<headscale server>`, `--accept-routes` and `--accept-dns=true`, but NixOS only applies them when
`services.tailscale.authKeyFile` is set, which no module does. So join by hand (below), or wire an auth key from agenix:

1. Create a preauth key on your [Headscale](https://headscale.net) instance:
   `headscale preauthkeys create --user <you> --reusable --expiration 30d`
2. Follow [secrets](secrets.md) to register your age keys, then create the
   secret (contents: the preauth key, one line) and wire it:

   ```nix
   # modules/desktop/networking/tailscale-authkey.nix
   { config, mylib, ... }:
   {
     age.secrets.tailscale-authkey.file = mylib.secretFile "tailscale-authkey.age";
     services.tailscale.authKeyFile = config.age.secrets.tailscale-authkey.path;
   }
   ```

3. Commit and rebuild. The machine registers
   itself on the next activation and re-authenticates silently from then on.

By hand, skipping all of the above:

```bash
sudo tailscale up \
  --login-server=https://<headscale server> \
  --accept-routes --accept-dns=true
```
