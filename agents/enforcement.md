# Enforcing the agent rules

**A proposal; none of it is enabled.** The rules and skills in this folder ([README](README.md)) are instructions, and nothing enforces them. What is below
would. Neither is a security boundary: a command matcher misses other spellings of the same action. Only a sandbox, or not giving the agent the
credentials, is one.

## Claude Code

Deny rules for `~/.claude/settings.json` (merge with what is there). They apply in every
permission mode. `//` is an absolute path, `~/` the home directory.

```json
{
  "permissions": {
    "deny": [
      "Bash(sudo *)",
      "Bash(doas *)",
      "Bash(run0 *)",
      "Bash(pkexec *)",
      "Bash(nixos-rebuild *switch*)",
      "Bash(nixos-rebuild *boot*)",
      "Bash(nixos-rebuild *test*)",
      "Bash(darwin-rebuild *)",
      "Bash(colmena apply *)",
      "Bash(nh os switch *)",
      "Bash(nh os boot *)",
      "Bash(nh os test *)",
      "Bash(nh os rollback *)",
      "Bash(just apply *)",
      "Bash(just upgrade *)",
      "Bash(just vps *)",
      "Bash(just clean *)",
      "Bash(agenix *)",
      "Bash(j apply *)",
      "Bash(j upgrade *)",
      "Bash(j vps *)",
      "Bash(disko *)",
      "Bash(disko-install *)",
      "Bash(nix run *disko*)",
      "Bash(mkfs*)",
      "Bash(wipefs *)",
      "Bash(cryptsetup *)",
      "Bash(git push *--force*)",
      "Bash(git push -f *)",
      "Bash(git push * -f)",
      "Bash(git push * -f *)",
      "Bash(git push * +*)",
      "Read(//**/*.age)",
      "Read(~/.config/age/**)",
      "Read(~/.ssh/**)",
      "Read(//etc/agenix/**)",
      "Read(//run/agenix/**)",
      "Read(//run/agenix.d/**)",
      "Read(//var/lib/sbctl/**)"
    ]
  }
}
```

This blocks `just vps` outright, so the deploy skill could then only hand you the command. To
keep the skill's confirm-then-deploy flow, move the `vps` rules to `permissions.ask`.

Deny rules miss `git -C . push -f`, `bash -c '...'` and `ssh host sudo ...`. A `PreToolUse` hook
sees the whole call. Save as `~/.claude/hooks/hard-limits.sh`:

```bash
#!/usr/bin/env bash
input=$(cat)
input=${input//\\n/ ; }
if grep -Eq '(^|[^[:alnum:]_.-])(sudo|doas|pkexec|agenix|disko|disko-install|wipefs|cryptsetup|darwin-rebuild)([^[:alnum:]_.-]|$)|nixos-rebuild[^;|&]* (switch|boot|test)|nh os (switch|boot|test|rollback)|(just|j) [^;|&]*(apply|upgrade|vps|clean)|colmena apply|git[^;|&]* push[^;|&]*( --force| -f| \+)|\.age([^[:alnum:]_.]|$)|key\.txt|/(run|etc)/agenix|\.ssh/' <<<"$input"; then
  echo "Blocked by hard limits: activation, deploy, disk tools, sudo, force-push or secrets" >&2
  exit 2
fi
```

and register it:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|Read|Grep",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/hard-limits.sh",
            "onFailure": "block"
          }
        ]
      }
    ]
  }
}
```

It also blocks harmless commands that only mention these words, such as `grep sudo`.
`onFailure` needs Claude Code 2.1.295 or later.

References: [permissions](https://code.claude.com/docs/en/permissions),
[hooks](https://code.claude.com/docs/en/hooks).

## opencode

opencode 2 takes an ordered `permissions` list in `~/.config/opencode/opencode.json`; the last
matching rule wins, and `*` also matches `/`.

```json
{
  "$schema": "https://opencode.ai/config.json",
  "permissions": [
    { "action": "shell", "resource": "sudo *", "effect": "deny" },
    { "action": "shell", "resource": "doas *", "effect": "deny" },
    { "action": "shell", "resource": "run0 *", "effect": "deny" },
    { "action": "shell", "resource": "pkexec *", "effect": "deny" },
    {
      "action": "shell",
      "resource": "nixos-rebuild *switch*",
      "effect": "deny"
    },
    { "action": "shell", "resource": "nixos-rebuild *boot*", "effect": "deny" },
    { "action": "shell", "resource": "nixos-rebuild *test*", "effect": "deny" },
    { "action": "shell", "resource": "darwin-rebuild *", "effect": "deny" },
    { "action": "shell", "resource": "colmena apply *", "effect": "deny" },
    { "action": "shell", "resource": "nh os switch *", "effect": "deny" },
    { "action": "shell", "resource": "nh os boot *", "effect": "deny" },
    { "action": "shell", "resource": "nh os test *", "effect": "deny" },
    { "action": "shell", "resource": "nh os rollback *", "effect": "deny" },
    { "action": "shell", "resource": "just apply *", "effect": "deny" },
    { "action": "shell", "resource": "just upgrade *", "effect": "deny" },
    { "action": "shell", "resource": "just vps *", "effect": "ask" },
    { "action": "shell", "resource": "just clean *", "effect": "deny" },
    { "action": "shell", "resource": "agenix *", "effect": "deny" },
    { "action": "shell", "resource": "disko*", "effect": "deny" },
    { "action": "shell", "resource": "nix run *disko*", "effect": "deny" },
    { "action": "shell", "resource": "mkfs*", "effect": "deny" },
    { "action": "shell", "resource": "wipefs *", "effect": "deny" },
    { "action": "shell", "resource": "cryptsetup *", "effect": "deny" },
    { "action": "shell", "resource": "git push *--force*", "effect": "deny" },
    { "action": "shell", "resource": "git push * -f", "effect": "deny" },
    { "action": "shell", "resource": "git push -f *", "effect": "deny" },
    { "action": "shell", "resource": "*.age", "effect": "deny" },
    { "action": "read", "resource": "*.age", "effect": "deny" },
    { "action": "read", "resource": "*.config/age/*", "effect": "deny" },
    { "action": "read", "resource": "*.ssh/*", "effect": "deny" },
    { "action": "read", "resource": "/etc/agenix/*", "effect": "deny" },
    { "action": "read", "resource": "/run/agenix*", "effect": "deny" },
    { "action": "read", "resource": "/var/lib/sbctl/*", "effect": "deny" }
  ]
}
```

With any shell deny rule configured, opencode also refuses commands its scanner cannot analyze,
such as `eval`. The read rules do not cover `cat` in the shell. Checked against the 2.5.1 source
(`permission/policy.ts`, `shell/permissions.ts`); see also the
[permissions docs](https://opencode.ai/docs/permissions/).
