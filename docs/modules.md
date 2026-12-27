# Modules

How a file in [`modules/`](../modules) becomes part of a machine, and where a new one goes. Everything there is a plain NixOS module.

**A new file in a role folder is active at once on every machine of that role.** A role imports every `.nix` file in its folder and every subfolder with a
`default.nix` (`scanPaths` in [`lib/default.nix`](../lib/default.nix)), so there is no list to keep. Nix only sees it after `git add`.

| Folder | Role | Machines |
| --- | --- | --- |
| [`base/`](../modules/base) | Nix itself, secrets, zram, remote builders | All |
| [`desktop/`](../modules/desktop) | One user's whole desktop, with [`hardening/`](hardening/README.md) | `home`, `home-eac` |
| [`server/`](../modules/server) | SSH, users and kernel settings of a server. Brings `base/` | [`cloud`](../hosts/cloud) |

These do nothing until a machine imports them by name:

| Module | What it does | Imported by |
| --- | --- | --- |
| [`eac/`](eac.md) | The kernel that Easy Anti-Cheat accepts (`kernel.nix`), and its boot entry (`boot-entry.nix`) | `home-eac` and `home` |
| [`gaming-kernel.nix`](../modules/gaming-kernel.nix) | CachyOS kernel with its binary cache, `ntsync` and the `scx_lavd` scheduler | `home` |
| [`firehose.nix`](../modules/firehose.nix) | The bot and its databases | `cloud` |
| [`headless-recovery.nix`](../modules/headless-recovery.nix) | A machine without a screen keeps booting towards SSH after a fault | `cloud` |
| [`watchdog.nix`](../modules/watchdog.nix) | [Reboot after a panic or a hang](#reboot-after-a-panic-or-a-hang) | `home`, and `cloud` through the one above |
| [`agent.nix`](../modules/agent.nix) | A server that also runs coding agents | No machine yet |
| [`nushell-login.nix`](../modules/nushell-login.nix) | Nushell as the login shell. It rejects `&&`, which the commands in these documents use | No machine |

The machines themselves are in [`outputs/x86_64-linux/`](../outputs/x86_64-linux).

## Where a new piece goes

1. A program or service for the desktop: the fitting folder of `desktop/`, one file each, with its config in `$HOME` in the same file.
2. Something only one machine needs: `hosts/<machine>/`, imported from its `default.nix`.
3. A value that several files need, such as an address: [`vars/`](../vars), not here.
4. `base/` only if every machine should have it. It changes the server too.

More, with the commands, in [Working on this repo](development.md#adding-things).

## Switches

A role is all or nothing, except for these options:

| Option | Default | On in |
| --- | --- | --- |
| `modules.desktop.gaming.enable` | off | `home`, `home-eac` |
| `modules.desktop.gaming.bongoCat.enable` | off | `home`, `home-eac` |
| `modules.desktop.gaming.scx.enable` | off | `home` |
| `modules.zram.enable` | on | All |
| `modules.remote-builders.enable` | off | |
| `hardening.*` | see [off-by-default.md](hardening/off-by-default.md) | |

## Reboot after a panic or a hang

[`watchdog.nix`](../modules/watchdog.nix) is about availability, not attacks. 20 seconds after a kernel panic the
machine reboots. The hardware watchdog (`/dev/watchdog0`, the chipset's "SP5100 TCO timer") resets it when systemd stops answering for 30
seconds. Neither was tried here.

- Verify: `sysctl kernel.panic` prints 20 and `systemctl show -p RuntimeWatchdogUSec` prints 30s.
- Not known: whether the watchdog pauses while the desktop is suspended.
- Roll back: remove the import and reboot. It is in [`hosts/home/default.nix`](../hosts/home/default.nix).
