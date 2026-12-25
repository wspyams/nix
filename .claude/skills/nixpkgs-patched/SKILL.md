---
name: nixpkgs-patched
description: Carry a nixpkgs pull request, commit or fix here before it reaches the pinned nixpkgs, and drop it again afterwards. Use when a package or module in nixpkgs is broken or too old and the fix is not in the pin yet.
---

# Carry a nixpkgs patch

It is a workaround: it gets a row in `docs/workarounds.md` in the same change, with the PR and how to see that it can go. There is no nixpkgs fork, and none is
needed. Activation is the user's.

## 1. Is it needed?

```sh
gh pr view <pr> --repo NixOS/nixpkgs --json state,mergeCommit,baseRefName,commits,files
nix eval --raw .#nixosConfigurations.home.pkgs.<name>.version
```

- Merged already: see whether it has reached `nixos-unstable`. Then moving the pin is the fix (skill `update-pins`), with everything else that moves.
- Not merged: read the whole diff as code from a stranger that will run here, as root if it is a module or a service. The skill `nixpkgs-review` says how.

## 2. The smallest way that works

1. **An option or an override.** Often the package takes another version or a patch without any change to nixpkgs.
2. **One package:** an overlay in `overlays/`, named in `overlays/default.nix`, as `overlays/chatterino7.nix` does. For a fix in the package's source,
   `overrideAttrs` with `patches = (prev.<name>.patches or [ ]) ++ [ ... ]` and `fetchpatch2` with a fixed commit URL and its hash. A URL of a whole PR
   changes with every push.
3. **A module, or several packages:** patch the pin itself.

   ```sh
   tack patch add nixpkgs https://github.com/NixOS/nixpkgs/commit/<commit>
   git add .tack && git diff --cached -- .tack
   ```

   `tack` copies the patch to `.tack/patches/nixpkgs/`, builds the patched tree and writes its hash to the lock. Give it a commit, not the PR, which
   `tack patch update` would fetch again with whatever was pushed since. This has a cost: evaluation finds the patched tree only in the local store. Every other place that evaluates the flake (CI, the weekly pin
   update, the desktop's unattended upgrade after a garbage collection) fails until `tack materialize` ran there. Tell the user before choosing this.

The overlays apply to the desktop only. A patched pin changes `cloud` too: if the server is not the task, its derivation has to stay the same:

```sh
nix eval --raw .#nixosConfigurations.cloud.config.system.build.toplevel.drvPath
```

## 3. Check

```sh
nix build --no-link --print-out-paths .#nixosConfigurations.home.pkgs.<name>
just check
nix build --no-link .#nixosConfigurations.home.config.system.build.toplevel
```

Then the case that was broken: run the program, or read the generated unit. If the patch makes much more rebuild than the package, say so.

One commit: the patch, its row in `docs/workarounds.md` and nothing else.

## 4. Drop it

When the pinned nixpkgs has the change, a patch no longer applies, and an overlay silently holds back the newer version. With every pin update, compare the row in
`docs/workarounds.md` with the pinned source. Remove the overlay file and its line, or `tack patch rm nixpkgs <source as in pins.toml>`, then the row, and
check again.

To go back before that: revert the commit. If it was activated, the user boots the previous generation first.
