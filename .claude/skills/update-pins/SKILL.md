---
name: update-pins
description: Update or pin dependencies in .tack safely, audit what moved, and undo it. Use when bumping nixpkgs or another pin, merging the weekly update pull request, or finding which pin broke something.
---

# Update the pins

Updating and activating are two steps, and the second is the user's. Never combine an update with a `cloud` change: if access breaks, the cause must be clear.

## Before

- `git status` is clean and `just check` passes, so that there is something to compare with.
- Look in `docs/workarounds.md` for the pins that will move. `chaotic` and `epic-games-launcher` are frozen: they move only when named, and each
  row says when it may.
- `nur-packages` is our own repo, `~/nur-packages`: Fresnel, VODKA and twitch-dlp-mod. It moves when something was pushed there.
- `nixium` is our own repo too, `~/nixium`: the module that configures Helium.
- `secrets` moves after a change in `~/nix-secrets` (`just update secrets`), and `bot` only when asked. A new `bot` revision has to be pushed to `wspyams/bot` for CI.
- Note the server's derivation: `nix eval --raw .#nixosConfigurations.cloud.config.system.build.toplevel.drvPath`

## Update

```sh
just outdated            # what is behind; changes nothing
just update <pin>        # only the pins the task needs; without a name, all of them
git diff -- .tack
```

## Audit what moved

For every pin with a new `rev` whose module or code is used here (`grep -rn 'inputs\.<pin>' --include='*.nix' .`), read what changed upstream. Look for:

- `nix.settings`: substituters, trusted keys, trusted users. These are as good as root
- services or activation scripts that run as root, polkit and `sudo` rules
- files with a wider mode or another owner
- `mkForce` that replaces a setting of this repo

A third-party pin follows a tag or a fixed revision where there is one. If it has to follow a branch, say why next to it.

## Check

```sh
just check
nix build --no-link .#nixosConfigurations.home.config.system.build.toplevel .#nixosConfigurations.cloud.config.system.build.toplevel
nix store diff-closures /run/current-system $(nix build --no-link --print-out-paths .#nixosConfigurations.home.config.system.build.toplevel)
```

Read the last one for removals, major versions, and a new kernel or systemd, which need a restart. A deprecation warning is the next failure: report it.
`nixpkgs` moves the server too: say so, and what changes there.

One commit for the pins, with the result of the audit in its message.

## Undo

- Not activated: `tack undo`, or revert the commit.
- Activated: the user boots or switches to the previous generation, then revert the commit.
- To find the bad pin, move one at a time.
- `just clean` deletes the generations one would go back to. Not before the update has proven itself.
