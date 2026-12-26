# Desktop hardening

What [`hardening/`](../../hardening) changes on `home` and `home-eac`, how to check each control and how to turn it off again. The desktop role,
[`modules/desktop/default.nix`](../../modules/desktop/default.nix), imports it. `cloud` has its own settings in [`modules/server/`](../../modules/server) and
[`hosts/cloud/`](../../hosts/cloud) and does not use it. File names without a folder are in `hardening/`.

| Read | For |
| --- | --- |
| [off-by-default.md](off-by-default.md) | Stronger controls that could lock you out: how to turn each on, and the way back |
| [testing.md](testing.md) | What to try after a switch that changed something here |
| [rejected.md](rejected.md) | Controls that were considered and left out, with the reason |

Everything on by default was chosen so that it cannot lock you out. Controls that could are options under `hardening.*`
that are off until a host turns them on.

"VM" in these files means a NixOS VM test with the pinned kernel, Lix, Docker 29 and OpenRGB, run next to the same machine
without `hardening/`. It has no GPU, no real USB or I2C devices, no Tailscale and no desktop session, so the
[breakage tests](testing.md) are still yours to run.

## Sandboxed apps

[`nixpaks/`](../../hardening/nixpaks) wraps apps that handle files, pages or messages from strangers with [nixpak](https://github.com/nixpak/nixpak)
(bubblewrap). Each one sees only the folders below, the GPU and the display. SSH keys, agenix secrets and the data of other apps are out of reach. So is
`127.0.0.1` on this machine, except for Helium and Discord.

| App | Network | Can write | Can read | Desktop access |
| --- | --- | --- | --- | --- |
| Helium | Yes, with `127.0.0.1` | Its profile and cache, `~/Downloads` | `~/Documents`, `~/Pictures`, `~/Videos` | Audio, screen sharing, links, notifications, media keys, KeePassXC, security keys |
| Discord Phoenix | Yes, with `127.0.0.1` | `~/.local/share`, `~/.local/state` and `~/.cache`, only `discord-phoenix` in each, `~/Downloads` | `~/Pictures`, `~/Videos` | Audio, screen sharing, links, notifications, tray |
| OBS | Yes | `~/.config/obs-studio`, `~/Videos` | `~/Pictures` | Audio, PipeWire, screen capture, tray |
| Steam | Yes | `~/.local/share/Steam`, `~/.steam`, `~/.config/SLSsteam`, `~/.config/unity3d` | | Audio, X11, controllers, links, tray |
| Heroic | Yes | `~/.config/heroic`, `~/.local/share/umu`, `~/Games/Heroic` | | Audio, X11, controllers, links, tray |
| mpv | Yes | `~/Videos` | `~/Documents`, `~/Downloads`, `~/Music`, `~/Pictures`, `/mnt` | Audio |
| imv | No | Nothing | All of `~`, `/mnt` | None |

Helium, Discord and OBS also get files picked in the file chooser. Files dragged in from a folder they cannot read do not arrive.

- **Own home:** for OBS, Steam and Heroic everything else in `~` is `~/.var/app/<app ID>`. A game that saves somewhere not listed above saves there, and
  does not find a save from before in the real `~`: move it, or add its folder to the policy.
- **OBS:** record to `~/Videos`. A recording path of `~` ends up in `~/.var/app/com.obsproject.Studio`.
- **Discord:** Rich Presence works for games that send it. Discord cannot see processes, so it does not detect other games by itself. It keeps its login
  in its own data folder, not in the keyring.
- **Games:** raw access, for gyro and touchpad, only to controllers of Sony, Nintendo and Valve. No Steam Input virtual controller, which needs
  `/dev/uinput`. Installing to another folder needs that folder in the policy.
- **mpv:** cannot open a file from anywhere else, `/tmp` included. Its screenshots go to `~/Videos/screenshots`.
- **Helium's extensions:** the ones listed in [`helium.nix`](../../modules/desktop/apps/helium.nix) belong to the policy after the first start. Removing
  one from the list, or booting a generation without the list, deletes it with its data. Before that, back up `~/.config/net.imput.helium` with Helium closed.
- **Helium:** the key of its cookies comes from the Secret portal, which gives each app only its own. Helium without the sandbox cannot read these
  cookies, so a roll back logs you out.

The device folders in `/dev` and Discord's socket for games are made at boot and login. Reboot after the switch that brings them.

Roll back one app: `pkgs.nixpaks.<app>` back to `pkgs.<app>` in its module, for Helium remove the `package` line, and for OBS use `programs.obs-studio`. Settings
and profiles are the same either way, except for the cookies of Helium.

Another app: a policy next to the others, a line in [`default.nix`](../../hardening/nixpaks/default.nix), and `pkgs.nixpaks.<app>` in its module.

## Sunshine

[`sunshine.nix`](../../modules/desktop/networking/sunshine.nix) adds two limits that hold on the tailnet too:

- Clients that do not encrypt the stream are refused.
- The web UI answers only on this machine, so the PIN of a new client is entered here, at `https://localhost:47990`.

Because of these settings, Sunshine ignores `~/.config/sunshine/sunshine.conf`, and the web UI cannot save settings: change them in the module.

## On by default

To roll back one control, set the option in the last column in [`hosts/home/default.nix`](../../hosts/home/default.nix) and rebuild. To roll back all of
it, remove `../../hardening` from [`modules/desktop/default.nix`](../../modules/desktop/default.nix), or boot the previous generation. None of these changes state on disk.

| Control                                               | Threat                                                                                                 | May break                                                                                                                                        | Verify                                                                                                                    | Roll back                                                                                                                      |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `hardening.internetBlockedPorts` (22, 7767, Sunshine) | Anyone on the internet reaching sshd, Sunshine and an agent daemon that runs commands as you           | SSH, Fresnel or Moonlight clients that connect to the public address. Private addresses and the tailnet still work                               | From a phone on mobile data, `nc -vz <public address> 22` times out. `sudo iptables -S hardening-internet` ends in `DROP` | `hardening.internetBlockedPorts = [ ];`                                                                                        |
| `hardening.ssh.tailnetOnly` | Anyone who is not on the tailnet reaching sshd, on a LAN too | SSH from the LAN. No key is authorized, so no use was lost | `nc -vz <LAN address> 22` from another device times out | Remove it from `hosts/home/default.nix` |
| Forwarding policy `DROP`                              | This machine relaying a stranger's packets: Docker's forwarding was on with nothing refusing them      | Connection sharing in NetworkManager, libvirt networks, or a Tailscale subnet router, none of which is set up here                               | `sudo iptables -S FORWARD \| head -1` prints `-P FORWARD DROP`                                                            | Remove the rule in [`network.nix`](../../hardening/network.nix), then `sudo iptables -P FORWARD ACCEPT` (and `ip6tables`) or reboot: the kernel keeps the old |
| Docker publishes on loopback                          | `-p 5432:5432` opening a database to the internet, since Docker's rules bypass the NixOS firewall      | Reaching a container from another device. Name the address, `-p 0.0.0.0:8080:80`, and open the port in the firewall | `docker run -d -p 8080:80 <image>`, then `ss -tln \| grep 8080` shows `127.0.0.1`                                         | `lib.mkForce` both settings in [`docker.nix`](../../hardening/docker.nix)                                                              |
| Rootless Docker, nobody in the `docker` group | A process running as you becoming root through Docker | Ports below 1024; containers stop at logout; data from before is only in `sudo docker` | `id -nG` has no `docker`; `docker info` lists `rootless` | Revert [`modules/desktop/dev/docker.nix`](../../modules/desktop/dev/docker.nix) |
| SSH keys only from [`users.nix`](../../modules/desktop/system/users.nix)                        | A process running as you adding its own key to `~/.ssh/authorized_keys`                                | `ssh-copy-id` to this machine. That file did not exist, so nothing in use changed                                                                | `sudo sshd -T \| grep authorizedkeysfile` lists only `/etc/ssh/authorized_keys.d/%u`                                      | `services.openssh.authorizedKeysInHomedir = lib.mkForce true;`                                                                 |
| ICMP redirects ignored, never sent                    | A neighbour on the network segment changing this machine's IPv6 routes                                 | Networks that depend on redirects; rare                                                                                                          | `sysctl net.ipv6.conf.enp5s0.accept_redirects` is 0                                                                       | `boot.kernel.sysctl."net.ipv6.conf.*.accept_redirects" = lib.mkForce 1;`                                                       |
| 16 socket protocols not loaded on demand              | Kernel bugs in protocols nobody uses, which any process can load by opening a socket                   | SCTP, CAN bus, NFC, AFS, L2TP and IPsec tools that use the old `af_key`. `sudo modprobe <module>` still loads one                                | `python3 -c 'import socket; socket.socket(29, 3, 1)'` fails and `lsmod \| grep '^can'` is empty                           | `boot.blacklistedKernelModules` has no per-item off switch: `sudo modprobe` it, or delete it from [`kernel.nix`](../../hardening/kernel.nix)                 |
| `dev.tty.ldisc_autoload = 0`                          | The same for terminal line disciplines (`n_gsm`, `n_hdlc`)                                             | SLIP or PPP started without root                                                                                                                 | `sysctl dev.tty.ldisc_autoload`                                                                                           | `boot.kernel.sysctl."dev.tty.ldisc_autoload" = lib.mkForce 1;`                                                                 |
| `net.core.bpf_jit_harden = 1`                         | Placing chosen bytes in executable kernel memory through a seccomp or socket filter                    | Nothing known. System calls in sandboxed programs cost slightly more                                                                             | `sudo sysctl net.core.bpf_jit_harden`                                                                                     | `lib.mkForce 0`                                                                                                                |
| `kernel.dmesg_restrict = 1`                           | Kernel addresses leaking through the log on `home-eac`, whose kernel leaves this off                  | `dmesg` without sudo on `home-eac`                                                                                                              | `dmesg` as yourself is refused                                                                                            | `lib.mkForce 0`                                                                                                                |
| `security.sudo.execWheelOnly`                         | A service account using a bug in the setuid `sudo` binary                                              | sudo rules for users outside `wheel`. There are none, and you are in `wheel`                                                                     | `stat -c '%G %a' /run/wrappers/bin/sudo` prints `wheel 4510`                                                              | `security.sudo.execWheelOnly = lib.mkForce false;`                                                                             |
| `nix.settings.allowed-users = [ "@wheel" ]`           | A service account using a bug in the Nix daemon, which runs as root                                    | Nix commands run by accounts outside `wheel`. Yours, root's upgrade job and `just vps` are allowed                                               | `nix config show allowed-users`                                                                                           | `nix.settings.allowed-users = lib.mkForce [ "*" ];`                                                                            |
| OpenRGB sandbox                                       | A bug in OpenRGB's network protocol: it runs as root, and every local process, Sober included, can ask | Profiles stored outside `/var/lib/OpenRGB`, SDK clients on other machines, hardware detection (not limited on purpose, not tested on the device) | `systemd-analyze security openrgb` went from 9.6 to 7.1. Your devices are listed in the OpenRGB client                    | `lib.mkForce` the setting named in `journalctl -u openrgb`, or delete [`openrgb.nix`](../../hardening/openrgb.nix)                                            |

Reboot after the switch that brings rootless Docker: the old session keeps the `docker` group and the old file limit.

## What was already in place

- LUKS root, Secure Boot through lanzaboote, secrets through agenix.
- SSH with keys only and no root login; the default ciphers and per-source penalties of OpenSSH 10.
- Firewall on, with loose reverse-path filtering, which Tailscale needs.
- `sudo` asks for a password. `root` is the only trusted Nix user, and builds are sandboxed.
- From the kernel or systemd: no unprivileged BPF or userfaultfd, `ptrace` limited to child processes, `dmesg` for root
  only, SysRq limited to sync, SYN cookies, no source routing, zeroed allocations, randomized kernel stack offsets. The
  kernel of `home-eac` lacks the `dmesg` limit and the zeroed allocations.
- FireWire modules and the ax25, netrom, rose, x25 and rds protocols are blacklisted by nixpkgs.
- Flatpak (Sober) and the sandboxes that Helium, Discord and Steam bring themselves, all of which need unprivileged user namespaces.
- On `home-eac` only: kernel lockdown, enforced module signatures, no kexec.
