# Repo guide

NixOS flake for the desktop (`home`, and `home-eac` with another kernel), the server
`cloud` and the installer ISOs. `README.md` is the overview, `docs/README.md` lists every document. Those about the server, backups and security are private, in
`~/nix-secrets/docs/`. **This repo is public: no addresses, no personal data, nothing about weak spots.**

## Hard limits

- Never activate or deploy: no `nixos-rebuild switch|boot|test`, `nh os switch|boot|test|rollback`,
  or any recipe marked below as doing so. Build and evaluate; the user activates.
- Never deploy `cloud` unless the user confirms in chat right before it (skill `deploy-cloud`).
- Never run `disko`, partition, format, mount, enrol Secure Boot keys or change LUKS.
- No `sudo`. Give the user the command.
- Never force-push or rewrite history. Commit and push only when asked.
- Never read, print, decrypt or copy `.age` files, private keys or anything under `/run/agenix`
  or `/etc/agenix`. Secrets live in the private `nix-secrets` repo, not here.

## Layout

- `outputs/x86_64-linux/<machine>.nix`: one machine, and the roles and modules it imports. Files here, in `vars/` and in `nixos-installer/`
  load by themselves.
- `modules/`: plain NixOS modules (`docs/modules.md`). The roles are `base/` (both machines), `desktop/` (with `hardening/`) and `server/` (with `base/`).
  `eac/` and the files next to the folders do nothing until imported by name.
- A role imports every `.nix` file in its folder, and every subfolder with a `default.nix` (`mylib.scanPaths`). **A new file there is active
  at once on every host of the role.** What only one machine needs goes in `hosts/<machine>/`.
- `hardening/`: the desktop's hardening, one file per subject. `nixpaks/` has the sandboxed apps, used as `pkgs.nixpaks.<app>`.
- `vars/`: values that more than one file needs, as typed options: user and paths (`identity.nix`), monitors
  (`displays.nix`), the server's addresses and public keys (`servers.nix`, with the values from `private.nix` in `nix-secrets`). Do not hardcode them.
- Modules get `inputs`, `mylib` (`lib/`) and `myvars` (`vars/`) as arguments. Options of our own go under `modules.*`.
- `nixos-installer/`: the two ISOs.
- `nixos-installer/flake.nix` and `infra/flake.nix` wrap the main flake (`lib/sub-flake.nix`): same commit,
  same pins. Give them no inputs of their own.
- `infra/<provider>/<service>/`: OpenTofu code for what is outside NixOS. **`run.sh` can change the live service**: the user runs it.
- Our own packages (Fresnel, VODKA, twitch-dlp-mod) are in the repo `~/nur-packages`, which an overlay adds to `pkgs`. Modules here only hold settings.
- `overlays/`: changes to packages of nixpkgs. `templates/`: devenv projects.
- `.tack/`: the pins (`tack`, no `flake.lock`). `agents/`: global rules and skills (`docs/agents/README.md`).

## Conventions

- `$HOME` is managed by hjem (`hjem.users.<user>`), not Home Manager.
- The desktop is Niri with the Noctalia shell. kitty starts Nushell; zsh stays the login shell,
  so a broken Nushell config cannot block login.
- **`cloud` uses all of `modules/base/` and `modules/server/`**, and `modules/watchdog.nix`, like the desktop. A desktop change must
  leave the `cloud` derivation unchanged.
- No `|>` in this repo until `home` was activated with `modules/desktop/system/nix.nix`, which enables it: until then the running Nix
  cannot parse it. The same goes for every other place that evaluates the flake.
- No tests, assertions or wrapper scripts around tools that already do the job, unless the user asks for them.
- One concern per module. A comment only groups things or says what code cannot express. Change only what the task needs.
- Update only the pins the task needs.
- `git add` new files before evaluating, or Nix does not see them.
- Before inventing a pattern, see how nixpkgs does it. `mkForce` only with a reason next to it; every option has a `description`.
- Every document is in `docs/`, none next to the code. A new one gets a line in `docs/README.md`.
- A temporary workaround, a frozen pin or a patch gets a row in `docs/workarounds.md` in the same change, with what has to happen before it can go.

## Skills

In `.claude/skills/`: `debug-nixos`, `update-pins`, `secrets`, `desktop`, `new-host`, `nixpkgs-patched`, `nixpkgs-review`, and
`deploy-cloud`, which only the user starts. Global ones are in `agents/skills/`.

## Related repos

- `~/bot` (`wspyams/bot`): the bot that `cloud` runs, with its NixOS modules. The pin follows its local `main`. A change there reaches the server only after
  `just update bot`, a commit and a deploy, and CI needs it pushed.
- `~/nur-packages` (`wspyams/nur-packages`, **private**: it has patches for a private repo): our own packages. Push a change there, then
  `just update nur-packages` here.
- `~/nixium` (`wspyams/nixium`, private): the module that configures Helium. Push a change there, then `just update nixium` here.
- `~/nix-secrets` (`wspyams/nix-secrets`): encrypted secrets and who can read them. Edit it only when asked.

## Commands

| Recipe                       | Effect                                                      |
| ---------------------------- | ----------------------------------------------------------- |
| `just check`                 | pre-commit on all files, evaluates every host               |
| `just fmt`                   | formats every Nix file                                      |
| `just iso`                   | builds the installer ISO                                    |
| `just outdated`              | pins that are behind                                        |
| `just update [pin]`          | rewrites the pins                                           |
| `just apply`, `just upgrade` | **activates** this machine (`upgrade` bumps all pins too)   |
| `just vps`                   | **deploys** `cloud`                                      |
| `just backup-vps`            | reads `cloud` with sudo there; the user runs it          |
| `just clean`                 | **deletes** old generations (sudo)                          |
| `agenix -e`, `agenix -r`     | writes encrypted files in `~/nix-secrets`; the user runs it |

`j` is `just` for this repo from any directory, so the same warnings apply to it.

## Validate

```sh
nix build --no-link .#nixosConfigurations.home.config.system.build.toplevel
just check
# compare before and after a change: must be identical unless the server is the task
nix eval --raw .#nixosConfigurations.cloud.config.system.build.toplevel.drvPath
```

Say whether a change evaluates, builds or was tested at runtime.
