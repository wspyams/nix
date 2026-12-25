---
name: secrets
description: Add, change, rename or remove an agenix secret, wire it into a host, or fix one that does not decrypt. Use for anything about nix-secrets, .age files, agenix-rules.nix or /run/agenix.
---

# Secrets

The encrypted files are in the private repo `~/nix-secrets`, pinned here as `inputs.secrets`. **Never read, print or decrypt a value.** Editing one and
pushing that repo are the user's: prepare everything else and give them the command.

## Where things are

| What                    | Where                                                                                          |
| ----------------------- | ---------------------------------------------------------------------------------------------- |
| Who can decrypt what    | `~/nix-secrets/agenix-rules.nix`, with the public keys in `keys/`                              |
| A secret of the desktop | `<name>.age`, wired with `age.secrets.<name>.file = mylib.secretFile "<name>.age"`                   |
| A secret of the server  | `bot/<name>.age`. Every file there becomes `/run/agenix/<name>` on `cloud` by itself        |
| Exception               | `bot/feed-ca-key.age` is left out in `hosts/cloud/secrets.nix`: the server must not have it |

## Add or change one

1. For the desktop, add a rule to `agenix-rules.nix`. Files under `bot/` get theirs by existing, so a new one is created empty first.
2. The user runs `agenix -e <file>`, commits and pushes `~/nix-secrets`, and then `just update secrets`.
3. Wire it here, with the narrowest owner and mode that work (`owner`, `mode`). The consumer reads the path at runtime. Never `builtins.readFile` it: that
   puts it in the store.
4. Build the host, and commit `.tack` together with the wiring.
5. After the user activated it, check without reading:

```sh
stat -Lc '%a %U:%G' /run/agenix/<name>
```

A changed secret does not restart its service. Say which one has to be restarted.

## Remove or rename

Search both repos and `~/bot` for the name first. Remove the consumer and the wiring here, activate, and only then remove the file and its rule. A value the
server had stays readable for it in the git history and in older generations: only a new value ends that.

## When it fails

- **It does not decrypt on one machine:** its key is not in the rule. Compare `/etc/agenix/key.pub` there with `keys/<host>.pub`, then `agenix -r`.
- **Nix cannot find the file:** the pin is older than the file. `tack update secrets`.
- **A service gets "permission denied":** correct the owner. Do not widen the mode.
- **A deploy fails after a rule changed:** a file on the server is no longer encrypted to it.
