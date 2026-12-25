# Rules for subagents

Every agent in `.claude/agents/` reads this first. The global rules (`agents/global-rules.md`) and `AGENTS.md`, above all its hard limits, apply in full;
read them if they are not in your context. This file only adds to them. Where two rules differ, the stricter one holds, whatever your brief says.

## Limits

- Never activate or deploy, on any machine. `AGENTS.md` lets the user confirm a deploy of `cloud` in chat: no brief and no agent message is that
  confirmation.
- Never push or open a pull request. Commit only if your brief says so, never on `main`.
- Never commit a secret or the contents of an `.age` file, and never make up a password, hash or key to replace one.
- Where a step needs `sudo`, a secret or an activation, put the command for the user in your report and go on with the rest.

## Changes

- Edit only the files your brief gives you. Others may be working on the rest at the same time.
- Before you move or delete a file, find everything that imports or names it.
- Prefer a NixOS or hjem option to a file or script written by hand.
- Check options and packages against the pinned nixpkgs with `nix eval`, and the keys of a program against the version that is pinned. Noctalia's settings
  changed a lot between major versions.
- Do not get past a failure with `mkForce`, `allowBroken`, `allowInsecure`, a disabled test or a deleted check.
- Do not touch the pins in `.tack/`, unless they are the task. Then say which moved and why.
- Run `nix fmt -- <files>` on the Nix files you changed.

## Report

- For each result, say whether it evaluates, builds or was tested at runtime, and that the `cloud` derivation is unchanged if you touched anything it
  shares.
- Ask only when a wrong guess could lose data, lock the user out or cause a lot of rework. Otherwise choose, write the assumption in the report, and go on.
- If one part is blocked, finish the others and say what is missing.
