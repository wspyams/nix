# Working on this repo

How to add something, check it and get it onto a machine. [modules.md](modules.md) explains the module folders, and
[`AGENTS.md`](../AGENTS.md) has the limits and conventions for agents.

## How files are loaded

[`outputs/x86_64-linux/<machine>.nix`](../outputs/x86_64-linux) lists the role folders a machine has, and a role
[imports everything in its folder](modules.md). Everything in `modules/`, `hosts/` and `hardening/` is a plain NixOS module. The files in
`outputs/x86_64-linux/`, `vars/` and `nixos-installer/` are [flake-parts](https://flake.parts) modules and are loaded by themselves, except the `flake.nix` of the installer.

A module holds everything its feature needs, for instance `programs.niri.enable` *and* the `config.kdl` that [hjem](https://github.com/feel-co/hjem) writes into
`$HOME`, so the program and its config stay together.

## Adding things

- **Git is required.** This directory is a git repository and the flake
  only sees git-tracked files, so `git add` new files before `nix build`
  or `just apply` (use `git add -N` for a file you're still writing).

- **A feature** — create `<name>.nix` in the fitting folder of [`modules/desktop/`](../modules/desktop), modelled on its
  neighbours: its packages and services, and any `$HOME` config under
  `hjem.users.${user}` (with `user` from `myvars.identity`). **The file is active on every host of that
  role as soon as it exists.** Then `just apply` (or `sudo nixos-rebuild switch --flake .#home`).
  What only one machine needs goes in `hosts/<hostname>/`, imported from its `default.nix`.
- **A game** — the same in `modules/desktop/gaming/`, with its settings under
  `lib.mkIf config.modules.desktop.gaming.enable`.
- **An option of our own** — under `modules.*`, with a description.
- **A host** — the skill [new-host](../.claude/skills/new-host/SKILL.md) has the roles, the files, the
  secrets and the checks.
- **A secret** — add a rule to `agenix-rules.nix` in `~/nix-secrets`, run
  `agenix -e <name>.age`, and wire `mylib.secretFile "<name>.age"` into a
  module ([secrets](secrets.md#change-or-add-a-secret)).

## Personal values

The user name, home and repo path live in [`vars/identity.nix`](../vars/identity.nix)
(`myvars.identity.*` in a module). Monitor outputs and geometry live in
[`vars/displays.nix`](../vars/displays.nix) (`myvars.displays.main` / `.side`), and the
Niri config reads them. Change a value there, not in the modules.

## Commands

`just` lists every command. From any directory, `j` is `just` for this repo. `apply`, `upgrade` and `vps` change a running machine:
read `~/nix-secrets/docs/cloud.md` before `vps`.

```bash
just apply            # rebuild (via nh; alias: rebuild)
just upgrade          # bump the pins first, then the same
just update [pin]     # bump all pins, or one (`tack undo` rolls back; alias: update)
just outdated         # which pins are behind
just check            # hooks on every file, evaluate every host, validate the desktop config
just vps              # deploy cloud
just backup-vps       # copy cloud's Postgres and opt-out list to ~/backups/firehose
just iso [cloud]      # build the installer of the desktop, or of the server
just clean            # delete generations older than 30 days (sudo)
just fmt              # format the tree
nix develop           # agenix, ssh-to-age, mkpasswd, tack, just; installs the git hooks
```

## Git hooks

Entering `nix develop` (or `just hooks`) installs pre-commit hooks from
[`outputs/x86_64-linux/meta.nix`](../outputs/x86_64-linux/meta.nix): nixfmt, gitleaks and a check for merge-conflict markers.
False positives go in [`.gitleaks.toml`](../.gitleaks.toml).

## Pins

Dependencies are pinned with [tack](https://docs.manic.systems/tack), not flake inputs: [`.tack/pins.toml`](../.tack/pins.toml) declares them, `.tack/pins.lock.json` locks
them, and there is no `flake.lock`. To bump, run `just update`, check the diff, and commit the lock.

[Lix](https://lix.systems) comes from the `lix` pin, which follows its `main` branch, through the NixOS module in that repo
([`modules/base/nix.nix`](../modules/base/nix.nix)). It is built from source when the configured caches do not have it.

No rebuild needs `--impure`: the disko layout lives in the repo, so mounts are fully declarative.

## Our own packages

Fresnel, VODKA and twitch-dlp-mod come from the private repo
[wspyams/nur-packages](https://github.com/wspyams/nur-packages) (`~/nur-packages`), with their patches and pinned sources. This repo pins it as
`nur-packages`, and its overlay makes them `pkgs.<name>`. Modules here only hold settings.

Fresnel is built from MercuryWorkshop's private repo: `fresnel-daemon`, `fresnel-zed-proxy`, the `fresnel` CLI, the gpui
desktop client (with dmabuf panes), the headless compositor and the vendored Zed
editor (`zed` plus `remote_server`, both from the `zed/` submodule), plus its
desktop entry, icon and colour themes. The daemon is started on demand by the
client; there is no systemd service to enable.

Fetching these sources needs [GitHub credentials](secrets.md#github-credentials-for-the-private-repos).

```bash
cd ~/nur-packages && nix build .#fresnel     # after a change there; then commit and push it
just update nur-packages                     # in this repo, to use what was pushed
```

## Starting a project

`fit <name>` puts a [devenv](https://devenv.sh) setup in the current directory and allows its shell:
`node-go`, `rust` or `cpp`. The [templates](../templates) have no lock file, so a project starts
from the current packages; commit the `devenv.lock` it writes.

## Trying the bot in a VM

[`firehose-vm-test.nix`](../outputs/x86_64-linux/firehose-vm-test.nix) defines two VMs with the bot and its databases: `firehose-vm-test`, and
`firehose-vm-test-discord` with only the Discord gateway. They are not checks: nothing builds them by itself, and this page was written without running them.

```sh
nix build .#nixosConfigurations.firehose-vm-test.config.system.build.vm
```

- The VM reads the bot's secrets, decrypted, from `/tmp/bot-secrets`. Never use the real ones, and delete the folder afterwards.
- SSH is on port 2222 of the desktop and Grafana on 3300. Root's password is `test`, and the tailnet can
  reach every port: stop the VM when you are done.

## CI

The remote is [wspyams/nix](https://github.com/wspyams/nix).

- **[ci](../.github/workflows/ci.yml)** — on every push and pull request: the hooks, the secrets pin, and evaluation of
  `installer`, `home`, `home-eac`, `cloud` and `cloud-installer`. It builds the sandboxed apps, but no whole system. It never deploys. The
  `bot` pin is a path on the desktop, so CI clones it to that path with [`clone-firehose`](../.github/actions/clone-firehose/action.yml): push `~/bot`
  before you push a new `bot` pin.
- **[update](../.github/workflows/update.yml)** — every Friday: bumps the pins (except `bot`, `secrets` and frozen ones),
  checks the result and opens a pull request, which says what was not checked.
- **[build-installer-iso](../.github/workflows/build-iso.yml)** — by hand, and when the desktop's installer or disk layout changes on `main`
  ([install](install.md#building-the-installer-iso)).
- **Desktop** — not on GitHub: every Sunday at 05:00, or at the next boot after that, NixOS builds `main` from
  GitHub as the default for the next boot ([`auto-upgrade.nix`](../modules/desktop/system/auto-upgrade.nix)). It never reboots by
  itself. Push what you apply to `main`: anything else is replaced. cloud is deployed by hand.

`FIREHOSE_DEPLOY_KEY` does not exist yet, as far as is recorded: `~/nix-secrets/docs/todo.md` has the commands.

Settings on GitHub (Settings → Secrets and variables → Actions):

| Name                     | Kind     | What it is                                                             |
| ------------------------ | -------- | ---------------------------------------------------------------------- |
| `NIX_SECRETS_DEPLOY_KEY` | secret   | read-only deploy key of nix-secrets                                    |
| `FIREHOSE_DEPLOY_KEY`         | secret   | read-only deploy key of wspyams/bot; without it `cloud` fails   |
| `FRESNEL_TOKEN`          | secret   | fine-grained token of MercuryWorkshop that can read the contents of `fresnel`; without it `home` and `home-eac` fail |
| `NUR_PACKAGES_TOKEN`     | secret   | fine-grained token of wspyams that can read the contents of `nur-packages`; without it `home` and `home-eac` fail |
| `FORGEJO_HOST`           | secret   | host of the Forgejo server with the assistant's source: `forgejo` in `private.nix`, without `https://`. A secret so that logs hide it |
| `FORGEJO_TOKEN`          | secret   | token of that server that can read the source; without both `home` and `home-eac` fail |
