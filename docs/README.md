# Documentation

Every document of this repo, one line each. A document about one folder lives in that folder; everything else is here. A new document gets a line in this
list.

The overview of the repo is the [README](../README.md) at its root. What concerns the server, backups, security and open tasks is private, in
`~/nix-secrets/docs/`.

## Something is broken

| What happened | Go to |
| --- | --- |
| The lock screen does not let you in | [desktop.md](desktop.md#if-the-lock-screen-does-not-let-you-in) |
| A hardening control locked you out | [hardening/off-by-default.md](../hardening/off-by-default.md), the "Recover" line of that control |
| Fortnite does not accept the kernel any more | [modules/eac](../modules/eac/README.md) |
| Anything else on the desktop | Start an older generation from the boot menu, then look for the cause |

## Do something

- [development.md](development.md): add a feature or a host, the commands, pins, our own packages, CI.
- [secrets.md](secrets.md): who can read which secret, change or add one, tokens for GitHub and Amp.
- [install.md](install.md): install the desktop, Secure Boot, join the tailnet.

## Look something up

- [keybinds.md](keybinds.md): every key of the desktop.
- [desktop.md](desktop.md): how Niri and Noctalia are set up, change their settings, locking.
- [workarounds.md](workarounds.md): temporary fixes and frozen pins, and when each can go.

## Next to the code

- [modules/](../modules/README.md): how a file becomes part of a machine, where a new one goes, the switches, the watchdog.
  - [modules/eac/](../modules/eac/README.md): the second boot entry for Easy Anti-Cheat.
  - [modules/desktop/terminal/neovim/](../modules/desktop/terminal/neovim/README.md): the keys of Neovim.
- [hardening/](../hardening/README.md): the desktop's hardening: open ports, every control with its check and rollback.
  - [off-by-default.md](../hardening/off-by-default.md): stronger controls that could lock you out.
  - [testing.md](../hardening/testing.md): what to try after a switch.
  - [rejected.md](../hardening/rejected.md): what was left out, and why.
- [infra/](../infra/README.md): what is outside NixOS, as OpenTofu code.
  - [cloudflare/dns/](../infra/cloudflare/dns/README.md): the DNS record of the firehose.

## For agents and whoever maintains them

- [AGENTS.md](../AGENTS.md): limits, layout and conventions of this repo.
- [agents/](../agents/README.md): the global rules and skills, how they are linked, where they come from.
  - [global-rules.md](../agents/global-rules.md): the rules for every project.
  - [enforcement.md](../agents/enforcement.md): how the rules could be enforced. A proposal.
  - [evals/failure-log.md](../agents/evals/failure-log.md) and [evals/scenarios.md](../agents/evals/scenarios.md): what went wrong, and what the rules are tested with.
- [.claude/RULES.md](../.claude/RULES.md): what subagents get on top. The skills of this repo are in [`.claude/skills/`](../.claude/skills).
