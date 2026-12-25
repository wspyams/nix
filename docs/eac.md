# Easy Anti-Cheat (Fortnite)

Why `home-eac` exists, how to boot it, and what to do once per machine.

EAC v2 only accepts a boot chain that firmware verified with the **CachyOS EAC
CA**, and it rejects UKIs (the kernel would be re-signed with your key).
[lanzaboote](https://github.com/nix-community/lanzaboote) always installs UKIs signed with `/var/lib/sbctl`, so it can never
pass EAC. There is therefore a second system,
`home-eac`, built around CachyOS's signed kernel ([`kernel.nix`](../modules/eac/kernel.nix)). In `home`,
[`boot-entry.nix`](../modules/eac/boot-entry.nix) keeps its plain kernel + initrd on the ESP next to a
CachyOS-signed systemd-boot with its own firmware entry. The normal lanzaboote
entry stays the default; you only boot EAC on demand.

Requirements: UEFI, TPM 2.0 and AMD-Vi/IOMMU enabled in firmware, and NVIDIA
Turing or newer. The EAC kernel ships only signed **open** modules for
`stable`; Maxwell/Pascal/Volta would need the closed `legacy_580` branch
(`hardware.nvidia.open = false`, which this config does not do).

To play, reboot into the EAC entry once. The boot after that is the normal system again:

```bash
sudo efibootmgr -n 0001                     # the number of "CachyOS EAC" in `efibootmgr`
sudo bootctl set-oneshot cachyos-eac.conf
systemctl reboot
```

Once per machine, from `~/nixos`, after `just apply` put the files on the ESP: enroll the CachyOS CA next to your
Secure Boot keys, and add the firmware entry (partition 1 of the disk is the ESP):

```bash
rev=$(grep -m1 -oP 'frozen = "\K[0-9a-f]+' .tack/pins.toml)   # the chaotic pin
sudo NIXPKGS_ALLOW_UNFREE=1 nix run --impure "github:chaotic-cx/nyx/$rev#linux_cachyos-eac-bin.enroll"
sudo efibootmgr --create-only --disk /dev/nvme0n1 --part 1 --label "CachyOS EAC" --loader '\EFI\cachyos-eac\systemd-bootx64.efi'
```

Sanity checks inside the EAC entry (there is no `eac-status` on NixOS):

```bash
cat /proc/cmdline          # lockdown=integrity, module.sig_enforce=1, amd_iommu=on, intel_iommu=on, iommu.passthrough=0, lsm=..., sysctl.kernel.kexec_load_disabled=1
cat /sys/kernel/security/lockdown
cat /sys/kernel/security/lsm
cat /proc/sys/kernel/kexec_load_disabled
```

Notes:

- The EAC kernel, loader and CA are signed by CachyOS, **not** by your sbctl
  key. `sbctl verify` reports them as not signed; do not re-sign them, and do
  not add `EFI/cachyos-eac/*` to sbctl's file database.
- Re-enrolling keys (`sbctl enroll-keys --microsoft`) replaces `db` and drops
  the CachyOS CA, so EAC stops passing. Run the enroll command above again.
- EAC's Windows bootstrapper checks for the literal `intel_iommu=on` string
  even on AMD. The EAC entry keeps `amd_iommu=on` (which actually enables
  AMD-Vi) and adds `intel_iommu=on` as a no-op to satisfy that check. Do not
  remove it while you still want Fortnite to start.
- Fortnite's Performance Mode crashes in vkd3d-proton as soon as it enables
  the `VK_NV_raw_access_chains` device extension. The EAC system sets
  `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains` for the whole session.
- The launcher itself comes from the separate `epic-games-launcher` pin
  (Hy4ri's repackage of Epic's daily `.deb`). The pin is [frozen](workarounds.md):
  `tack update epic-games-launcher` moves it to what Epic currently ships.
- `module.sig_enforce=1` means DKMS/out-of-tree modules do not load. The
  config only uses in-tree modules plus Chaotic's signed NVIDIA open modules.
- Both reboot commands are needed: the first picks the CachyOS-signed systemd-boot, the second our
  entry in it. Without the second it follows lanzaboote's default and boots the normal system.
- Fortnite installs through the Epic Games Launcher in the EAC entry. If
  Epic's EAC installer fails inside the launcher sandbox, rerun its `pkexec`
  command from the desktop with `systemd-run --user --wait --pipe` in front.
