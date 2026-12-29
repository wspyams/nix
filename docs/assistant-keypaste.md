# Logins for the assistant from keypaste

[`assistant-keypaste/`](../modules/desktop/apps/assistant-keypaste) lets the assistant ask for logins and one-time codes from a KeePass vault that
[keypaste](https://github.com/notinferred/keypaste) has open on the desktop. Each use is allowed twice: on the assistant's card, and on keypaste's.

```text
assistant ── plugin ── /run/assistant-keypaste/socket ── proxy.ts, as yamil ── keypaste mcp ── keypaste app
```

- [`package.nix`](../modules/desktop/apps/assistant-keypaste/package.nix): keypaste's `.deb`. Not in nixpkgs.
- [`proxy.ts`](../modules/desktop/apps/assistant-keypaste/proxy.ts): lists the logins in one folder and asks for one of them. Nothing else gets through.
- [`plugin/`](../modules/desktop/apps/assistant-keypaste/plugin): the assistant's secret source. It ends up at `/etc/assistant-keypaste/plugin`.

Only items directly in the folder `Assistant` with an `https://` website are offered. Passkeys, notes and other fields never are.

## Set up

1. Before keypaste's first start, turn on its offline mode. Otherwise it asks its server for the icon of every website in the vault and sends crash
   reports. With a `~/.keypaste/app.toml` already there, use Settings › General › Offline mode instead.

   ```sh
   mkdir -m 700 ~/.keypaste && printf '[[internet]]\noffline_mode = 1\n' > ~/.keypaste/app.toml
   ```

2. `keypaste use <path of the vault>`, then open keypaste and unlock it. Turn off Settings › General › Open at login: it would start the version of today
   from the Nix store after every update.
3. Make a folder `Assistant` at the top of the vault and move the logins there, each with its website.
4. In the assistant's app, add a plugin from the folder `/etc/assistant-keypaste/plugin`.
5. Let the assistant search for a login. It finds none, but now keypaste knows that something without a name asks. In keypaste, Agents › All agents ›
   Can see › You pick: tick only the folder `Assistant`.

After choosing another vault with `keypaste use`: `sudo systemctl stop assistant-keypaste.service`. The next request starts it again.

## Allow a login

Tap **Allow once** in the assistant's app, then **Allow once** on keypaste's card within 17 seconds. Deny a card of keypaste that comes without a tap in
the app just before it. Do not use **Always allow** in the app: then keypaste's card comes without one.

A one-time code is an entry of its own, asked for when the page wants it.

## Update keypaste

Change `version` and `hash`. The `.deb` is checked against the build attestation of keypaste's release workflow:

```sh
v=<version>
curl -fLO "https://dl.keypaste.com/v$v/keypaste-app-$v-linux-x64.deb"
curl -fLO "https://dl.keypaste.com/v$v/keypaste-app-$v-provenance.sigstore.jsonl"
gh attestation verify "keypaste-app-$v-linux-x64.deb" --bundle "keypaste-app-$v-provenance.sigstore.jsonl" --repo notinferred/keypaste \
  --signer-workflow notinferred/keypaste/.github/workflows/release.yml --source-ref "refs/tags/v$v"
nix hash file "keypaste-app-$v-linux-x64.deb"
```

`proxy.ts` depends on the tools `find` and `ask` of `keypaste mcp` (`docs/mcp.md` there). Read their changes first.

## Remove

Remove the plugin in the assistant's app, then the folder of the module. The vault stays as it is.
