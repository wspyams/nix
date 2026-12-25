# What to test after a switch

For the first switch with [this hardening](README.md), and for every later change to it. None of these tests is recorded as done on the real machine.

Nothing here needs the session to restart except where it says so. Reboot once before you rely on the result: a module
that is already loaded stays loaded.

| Area             | Test                                                                                                       | If it fails, suspect                                          |
| ---------------- | ---------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------- |
| GPU              | `nvidia-smi`; a game or `vkcube`; video decoding in Helium                                                 | Nothing here touches it                                       |
| Suspend          | `systemctl suspend`, wake up, check keyboard, network and Tailscale                                        | `usbguard`, `lockKernelModules`                               |
| Audio            | Play and record; replug the USB audio device                                                               | `lockKernelModules`                                           |
| Screen sharing   | Share a window from Discord and from Helium                                                                | `restrictIoUring`                                             |
| Input method     | None is configured. Check that dead keys and the `us` layout still type in one app                         | Nothing here touches it                                       |
| Sandboxed apps   | Discord: a voice call, screen sharing, a link, an upload, the tray icon, Rich Presence of a game. Helium: still logged in, KeePassXC, a security key, a download. A stream through streamlink. An image from Nemo. OBS: a recording. Steam and Heroic: start a game, its saves are there, a controller, GameMode (`gamemoded -s`), Bongo Cat | [`nixpaks/`](../../hardening/nixpaks) |
| Games            | Steam native, Proton, Heroic, osu!, Sober; one game with a controller plugged in while running             | `usbguard`, `lockKernelModules`, `restrictIoUring`            |
| Easy Anti-Cheat  | Boot the EAC entry ([eac.md](../eac.md)), start Fortnite; `cat /sys/kernel/security/lsm` still ends in `bpf`            | Sysctls in [`kernel.nix`](../../hardening/kernel.nix). The kernel command line is unchanged |
| Docker           | `docker run --rm hello-world`; `sudo docker ps -a`; the bot's compose stack; `docker run --rm --device nvidia.com/gpu=all ubuntu nvidia-smi` | Rootless daemon (`journalctl --user -u docker`), loopback publishing |
| Fresnel          | A sandboxed agent session; the Android client over the tailnet                                             | `internetBlockedPorts` if the client uses the public address  |
| Sunshine         | Pair and stream with Moonlight, with keyboard, mouse and controller                                        | `internetBlockedPorts` if the client is not on the tailnet    |
| OpenRGB          | Devices listed, a colour change applies, the profile survives a reboot                                     | The sandbox in [`openrgb.nix`](../../hardening/openrgb.nix)                                  |
| Tailscale routes | Reach a host behind an accepted route                                                                      | Forwarding policy (this machine is only a client)             |
| Debuggers        | `gdb` on a new process                                                                                     | Nothing here touches it; attaching already needed sudo        |
| `just vps`       | `nix build .#nixosConfigurations.cloud.config.system.build.toplevel` as yourself, then the deploy       | `nix.settings.allowed-users`                                  |
