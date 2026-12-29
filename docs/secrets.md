# Secrets

Where the secrets are, who can read them, and how to change one. Never print a decrypted value; to check a secret, look at its mode, owner and date.

The `.age` files live in the private repo
[wspyams/nix-secrets](https://github.com/wspyams/nix-secrets), cloned at
`~/nix-secrets`. This repo pins it as `inputs.secrets`, so it still evaluates the
secrets but never contains them. [`private.nix`](../vars/private.nix) reads the addresses of the server from there too. [agenix](https://github.com/ryantm/agenix) decrypts them at activation, on each host with its own
`/etc/agenix/key.txt`, into `/run/agenix`.

## Who can read what

`agenix-rules.nix` in `~/nix-secrets` decides it:

| Files | Readable with |
| --- | --- |
| `*.age`, the desktop's | The personal key and the key of `home` |
| `bot/*.age`, the server's | The personal key and the key of `cloud` |

- The public keys are in `keys/`, under the machines' old names: `nixos.pub` is `home` and `firehose.pub` is `cloud`.
- The personal key opens everything, and without it no
  secret can be changed.
- Every file in `bot/` becomes `/run/agenix/<name>` on `cloud` by itself, except the ones that [`hosts/cloud/secrets.nix`](../hosts/cloud/secrets.nix) leaves out.
- Both hosts also try their SSH host key, a [leftover](workarounds.md) from before the post-quantum keys.

## Change or add a secret

```bash
agenix -e gh-token.age          # edit or create one, from any directory
agenix -e bot/redis-url.age     # the same for cloud
agenix -r                       # after changing agenix-rules.nix or keys/
```

Then publish it and move the pin here:

```bash
cd ~/nix-secrets && git add -A && git commit -m "gh-token" && git push
just update secrets && just apply      # and commit .tack
```

A secret of `cloud` needs a deploy instead of `just apply`. A changed secret does not restart its service.

A new secret of the desktop needs a rule in `agenix-rules.nix` first. The login password is the
[yescrypt](https://www.openwall.com/yescrypt/) hash in `user-password.age` (`nix develop -c mkpasswd -m yescrypt`).

The skill [secrets](../.claude/skills/secrets/SKILL.md) has the wiring, removing or renaming one, and what to do when a secret does not decrypt.

## A machine has a new key

After a reinstallation, or if `/etc/agenix/key.txt` was lost. agenix makes a new key at the next activation, and nothing is encrypted to it yet.

1. Put the content of `/etc/agenix/key.pub` of that machine into `~/nix-secrets/keys/nixos.pub` or `keys/firehose.pub`.
2. `agenix -r`, commit and push `~/nix-secrets`, `just update secrets`, and commit `.tack`.
3. Activate that machine.

On the desktop this has to happen **before** you depend on its login password.

## GitHub credentials for the private repos

Nix fetches three private repos: `wspyams/nix-secrets`, `wspyams/nur-packages` and Fresnel's source, `MercuryWorkshop/fresnel`. The `gh`
module writes a system `gitconfig` credential helper that reads `/run/agenix/gh-token`. That token
must have access to all three and a lifetime ≤ 366 days (organisational policy). On
a fresh machine, before the first activation has written `/etc/gitconfig`, run `gh auth setup-git`
once (or export `GH_TOKEN`).

## GitHub CLI

[`gh.nix`](../modules/desktop/terminal/gh.nix) installs `gh` and a wrapper that reads
`gh-token.age` into `GH_TOKEN` at runtime, so the token never sits in
`~/.config/gh` or the Nix store. Create the secret once:

```sh
agenix -e gh-token.age
```

Paste a plain GitHub token (classic PAT with `repo` + `read:org`; add
`workflow` if you drive Actions), save, publish it as above, and `just apply`. Rotate by editing the same secret and rebuilding — don't
run `gh auth login`, because `GH_TOKEN` takes precedence over anything it
stores.

## Certificate of the assistant's app

[`assistant-https.nix`](../modules/desktop/apps/assistant-https.nix) proves to Let's Encrypt that `derakkuma.yamil.sh` is ours with a DNS record, and
needs a Cloudflare API token for that: Zone → Zone → Read and Zone → DNS → Edit, only for the zone `yamil.sh`. `agenix -e acme-cloudflare-token.age`
takes the plain token. It can change every record of the zone, so it is not the one for [`infra/`](infra.md) and can be revoked alone.

## Amp CLI

[`amp-cli.nix`](../modules/desktop/dev/amp-cli.nix) installs [Amp](https://ampcode.com) and a wrapper that exports
`amp-api-key.age` as `AMP_API_KEY`, so `amp login` is never needed.
Create the token at ampcode.com → Settings → Security → access token, then:

```sh
agenix -e amp-api-key.age
```

Paste the token, save, publish it as above, and `just apply`. The same wrapper runs `amp --no-tui` as the `amp-runner`
systemd user service from login onward; it serves `$HOME` to threads created
on ampcode.com. `amp runner list` shows the running runners.
