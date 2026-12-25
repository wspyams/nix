---
name: debug-nixos
description: Find which layer failed and where to look. Use when something in this repo or on its machines is broken - an evaluation or build error, a failed activation, a dead unit, the desktop session, cloud unreachable, or a failing CI job.
---

# Debug this repo

1. **Service first.** If a machine or the session is down, going back to the previous generation comes before the investigation. That is the user's to run.
2. **Name the layer** before you touch code. A green evaluation says nothing about activation or runtime.

| Layer      | Sign                               | Look at                                                                                                            |
| ---------- | ---------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Evaluation | `nix eval` or `just check` fails   | The same command with `--show-trace`. A new file that is not `git add`ed does not exist for Nix                    |
| Build      | A builder fails, or a hash differs | `nix log <drv>`                                                                                                    |
| Activation | The switch fails after building    | Its output; `journalctl -b \| grep -i agenix`; hjem stops at the first missing link target                         |
| Boot       | Wrong kernel, errors at boot       | `journalctl -b -p err`; `readlink /run/booted-system /run/current-system`                                          |
| Service    | A unit failed or restarts          | `systemctl --failed`, `systemctl status <unit>`, `journalctl -u <unit> -b`                                         |
| Session    | Bar, launcher, lock screen, an app | `systemctl --user --failed`, `journalctl --user -b -p err`; the skill `desktop`                                    |
| Server     | `ssh cloud` does not answer        | `tailscale status`, then `tailscale ping cloud`, then `~/nix-secrets/docs/cloud.md`                               |
| Secrets    | `/run/agenix/<name>` missing       | The skill `secrets`                                                                                                |
| CI         | A job fails                        | `gh run list --workflow <file>`, `gh run view <id> --log-failed`                                                   |

Ask the configuration what an option became, instead of reading modules:

```sh
nix eval .#nixosConfigurations.<host>.config.<option>
```

**Your change or the pins?** `git log --oneline -5 -- .tack` and `git diff -- .tack`. If the pins moved, see the skill `update-pins`. Do not use `git checkout`
or `git stash` to get a clean tree: the uncommitted work is the user's.

**Prove the fix.** Run the exact command that failed, then `just check`, then build every affected host. On the server, read only; anything with `sudo` is
the user's. Report the evidence, not the intention.
