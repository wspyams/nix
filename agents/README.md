# Agent rules and skills

This file is for whoever maintains the rules and skills. No agent loads it by itself: [`agents.nix`](../modules/desktop/dev/agents.nix) links only `global-rules.md` and the
folders in `skills/`.

## What lives where

| Text                         | Holds                                                                    | Loaded                                      |
| ---------------------------- | ------------------------------------------------------------------------ | ------------------------------------------- |
| `agents/global-rules.md`     | Limits and habits for every project                                      | Always, in every project                    |
| `agents/skills/<name>/`      | How to do one kind of task, in any project                               | The description always, the rest on demand  |
| `AGENTS.md`                  | Map, hard limits and conventions of this repo                            | Always, in this repo                        |
| `.claude/skills/<name>/`     | How to do one kind of task in this repo                                  | As above, in this repo                      |
| `.claude/RULES.md`           | What subagents get on top of that                                        | When an agent of `.claude/agents/` starts   |
| `agents/evals/`              | [What went wrong](evals/failure-log.md), and [scenarios](evals/scenarios.md) that test the global rules | Never  |

Each fact has one home. The others link to it.

## How they are linked

| File                     | Linked at                                             |
| ------------------------ | ----------------------------------------------------- |
| `agents/global-rules.md` | `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md` |
| `agents/skills/<name>`   | `~/.claude/skills/<name>`                             |

[`agents.nix`](../modules/desktop/dev/agents.nix) makes these links with systemd user tmpfiles, at login. They point into the working tree
(`myvars.identity.repo`), not the Nix store, so an edit applies to the next agent session without
a rebuild. A new or removed skill directory needs an activation.

Claude Code reads both locations under `~/.claude`, and Fresnel runs Claude Code. opencode reads
its `AGENTS.md` and also `~/.claude/skills`, so the skills are not linked a second time.
`AGENTS.md`, `CLAUDE.md` and `.claude/skills/` are the guide and skills of this repo and need no
link.

The links follow whatever is checked out in the working tree. On a branch without `agents/` they
dangle, and work again once it is back. Removing the module or a skill leaves its link behind:
delete it by hand.

### When something is already there

systemd-tmpfiles does not replace what exists, so an older copy at the place of a link stays in use, without an error. Move it out of the
skills folder, then make the links without logging out:

```sh
mkdir -p ~/.local/state/skills-before-agents
mv -n ~/.claude/skills/<name> ~/.local/state/skills-before-agents/
systemd-tmpfiles --user --create
```

## Changing the rules

1. Name the decision that went wrong, and read the rule that should have covered it.
2. The rule exists and was ignored: another rule does not help. Add a scenario, move the rule or make it clearer, or enforce it
   ([enforcement.md](enforcement.md), not enabled yet).
3. The rule is missing or unclear: change the nearest one before you add one. It goes in the global rules only if it holds in every project.
4. What must always hold (authorization, secrets, trust, length of commit texts) stays in the global rules. A skill is loaded only when the agent thinks of
   it.
5. Every line costs attention in every session. Take out what repeats, but never a limit just because it is long.
6. Run the scenarios of the part you changed.

The file is not called `AGENTS.md`, because agents that work in this folder would then load it a second time.

## Skills

| Skill                                                          | Source                                                                       | Commit                                     | License          |
| -------------------------------------------------------------- | ---------------------------------------------------------------------------- | ------------------------------------------ | ---------------- |
| `diagnosing-bugs`, `grilling`, `retro`, `writing-for-agents`   | <https://github.com/ryan4yin/mattpocock-skills>, a fork of `mattpocock/skills` | `49dd158d1076134a641b33efb035946536778336` | MIT              |
| `find-docs`                                                    | <https://github.com/ryan4yin/nix-config>, after `upstash/context7`           | `125673aece230cbaeb400c7271e6481e9e5ad1b5` | MIT, both        |
| `git-delivery`, `review-comments-and-docs`                     | <https://github.com/ryan4yin/nix-config>                                     | `125673aece230cbaeb400c7271e6481e9e5ad1b5` | MIT              |
| `nixos` | <https://github.com/marceloeatworld/nixos-ai-skill>, the pin `nixos-ai-skill` | in `.tack/pins.lock.json` | none: linked from the Nix store, not copied here |

- **Unmodified:** the four from `mattpocock-skills`. Do not edit or format them, so that they can be compared with the source.
- **Rewritten for this setup:** the other three. Their licenses are next to them.
- `retro` runs only when the user calls it (`/retro`), and needs `writing-for-agents`.
- `find-docs` uses `ctx7` from nixpkgs. Its commands were checked against the help of 0.13.3; check them again when that moves. Its telemetry is
  off (`CTX7_TELEMETRY_DISABLED`).

### Adding or updating one

1. Download it to an empty folder and read every file: hidden instructions, network calls, scripts. It is a stranger's text that will steer an agent.
2. Take the license file along, and record source and commit in the table. The name must be new, also among `.claude/skills/`.
3. See which other skills it names. Take them too, or change the reference and say here that it is modified.
4. `shellcheck` or `py_compile` its scripts.
5. A new or removed folder needs an activation, an edit does not.
