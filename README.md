# yamil's NixOS

Here lies my NixOS configuration for all of my devices.

**[All documents](docs/README.md)** · [Install](docs/install.md) · [Develop](docs/development.md) · [Keybinds](docs/keybinds.md) ·
[Hardening](docs/hardening/README.md) · [Agents](docs/agents/README.md)

> [!NOTE]
> This is built for my hardware and needs private repos to evaluate.

## Machines

| Machine | What it is |
| --- | --- |
| [`home`](outputs/x86_64-linux/home.nix) | Desktop for work and games |
| [`home-eac`](modules/eac/kernel.nix) | The same desktop with a kernel that [Easy Anti-Cheat](docs/eac.md) accepts, as a second boot entry |
| [`cloud`](hosts/cloud) | VPS that runs the [firehose](modules/firehose.nix) |
| [`installer`, `cloud-installer`](nixos-installer) | Live ISOs with this repo on them |

## What is in it

The first hyperlink goes to the project, the second one to how it is set up here.

### System

|  |  |
| --- | --- |
| **Base** | [NixOS](https://nixos.org) unstable, built with [Lix](https://lix.systems) → [config](modules/base/nix.nix) |
| **Pins** | [tack](https://docs.manic.systems/tack) instead of flake inputs → [pins](.tack/pins.toml) |
| **Disk** | [disko](https://github.com/nix-community/disko): ext4 on LUKS → [layout](hosts/home/disko.nix), with [zram](modules/base/zram.nix) for swap |
| **Secure Boot** | [lanzaboote](https://github.com/nix-community/lanzaboote) → [config](modules/desktop/system/boot.nix), [setup](docs/install.md#secure-boot-lanzaboote) |
| **Secrets** | [agenix](https://github.com/ryantm/agenix), with the files in a private repo → [guide](docs/secrets.md) |
| **Home files** | [hjem](https://github.com/feel-co/hjem), a lightweight Home Manager → [config](modules/desktop/system/hjem.nix) |
| **Network** | [Tailscale](https://tailscale.com) with [Headscale](https://headscale.net) → [config](modules/desktop/networking), [firewall](docs/hardening/README.md) |

### Desktop

|  |  |
| --- | --- |
| **Compositor** | [Niri](https://github.com/niri-wm/niri) → [config](modules/desktop/shell/niri), [keybinds](docs/keybinds.md) |
| **Shell** | [Noctalia](https://github.com/noctalia-dev/noctalia): bar, launcher, notifications, lock screen → [config](modules/desktop/shell/noctalia.nix) |
| **Login** | [greetd](https://github.com/kennylevinsen/greetd) with [tuigreet](https://github.com/tuigreet/tuigreet) → [config](modules/desktop/shell/greetd.nix) |
| **Look** | [Catppuccin](https://github.com/catppuccin/catppuccin) Mocha with mauve, [JetBrains Mono](https://www.jetbrains.com/lp/mono/) → [theme](modules/desktop/shell/wayland.nix), [fonts](modules/desktop/shell/fonts.nix) |
| **Terminal** | [kitty](https://github.com/kovidgoyal/kitty) → [config](modules/desktop/terminal/kitty.nix) |
| **Command line** | [Nushell](https://www.nushell.sh) with [Starship](https://starship.rs), and [zsh](https://www.zsh.org) to log in → [config](modules/desktop/terminal) |
| **Editor** | [Neovim](https://neovim.io) → [config](modules/desktop/terminal/neovim) |
| **Monitor** | [btop](https://github.com/aristocratos/btop) → [config](modules/desktop/terminal/btop.nix) |

### Apps

|  |  |
| --- | --- |
| **Browser** | [Helium](https://github.com/imputnet/helium) → [config](modules/desktop/apps/helium.nix) |
| **Files** | [Nemo](https://github.com/linuxmint/nemo) → [config](modules/desktop/apps/nemo.nix), synced with [Syncthing](https://syncthing.net) → [config](modules/desktop/apps/syncthing.nix) |
| **Media** | [mpv](https://mpv.io), [imv](https://sr.ht/~exec64/imv/) and [OBS](https://obsproject.com) → [config](modules/desktop/apps) |
| **Passwords** | [KeePassXC](https://keepassxc.org) → [config](modules/desktop/apps/keepassxc.nix) |
| **Streaming** | [Sunshine](https://github.com/SunshineStream/Sunshine) to [Moonlight](https://moonlight-stream.org) → [config](modules/desktop/networking/sunshine.nix) |

### Development

|  |  |
| --- | --- |
| **Containers** | [Rootless Docker](https://docs.docker.com/engine/security/rootless/) → [config](modules/desktop/dev/docker.nix) |
| **Lang Templates** | [devenv](https://devenv.sh) → [templates](templates) |
| **Agents** | [Claude Code](https://code.claude.com/docs/en/overview), [opencode](https://opencode.ai) and [Amp](https://ampcode.com) → [rules and skills](docs/agents/README.md), [repo guide](AGENTS.md) |
| **DNS** | [OpenTofu](https://opentofu.org) → [code](infra) |

## Everyday commands

```sh
just apply       # rebuild this machine
just check       # hooks, every machine, the desktop's configs
just update      # move the pins; `tack undo` goes back
just vps         # deploy cloud
```

`just` alone lists the rest, and `j` works from any directory.

## License

[MIT](LICENSE). The skills in [`agents/skills/`](docs/agents/README.md#skills) have their own.
