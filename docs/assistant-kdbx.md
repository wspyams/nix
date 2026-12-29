# Logins for the assistant from the vault

[`assistant-kdbx/`](../modules/desktop/apps/assistant-kdbx) lets the assistant ask for a login or a one-time code from the owner's KeePass vault, and
sign in with a passkey from it. The owner allows each one in a Discord DM. The app's card shows the request too, but allowing it there gives nothing.

```text
vault ── copy ── /var/lib/assistant-kdbx ── reader.ts, as assistant-kdbx ─┬─ /run/assistant-kdbx/socket ─── plugin ── assistant
                                                                          └─ /run/assistant-kdbx-bot.sock ── Discord bot
```

- [`reader.ts`](../modules/desktop/apps/assistant-kdbx/reader.ts) alone has the password. It gives one entry, once, within a minute after the bot said
  that the owner allowed it. The name and website on the bot's card come from here.
- [`plugin/`](../modules/desktop/apps/assistant-kdbx/plugin) is the assistant's secret source. It ends up at `/etc/assistant-kdbx/plugin`.
- `assistant-kdbx-copy` copies the vault and its key file whenever they change. The paths are `keepass.database` and `keepass.keyFile` (or `null`) in
  `private.nix` of `nix-secrets`.

Without being asked, the assistant can search for names and websites, ten at a time.

## What is offered

An entry with a password and an `https` website. Never the login of one with a passkey, one with the tag `no-assistant`, or one in the recycle bin. Notes, attachments
and other fields never are. Of a one-time password only the current code, as an entry of its own.

## Passkeys

A passkey is used only if its entry has the tag `assistant-passkey` in KeePassXC. The tag `no-assistant` wins over it. If two for the same site have
it and the page does not say which, the request fails: tag only one.

The assistant clicks the site's passkey button with `browser_passkey`. The bot then shows the site, the page's address and the account from the reader, and
**Sign in once** signs that one request, within two minutes. The private key stays in the reader, which makes the signed data itself, so the address on the
card is the one the site checks. New passkeys are never made, and a passkey request in a frame of another page is declined.

A press can also confirm a change on the site, if the site asks for a passkey there. The browser stays signed in afterwards: end that by signing out on the
site.

## Set up

1. Enter the vault's password once. It is stored encrypted, and only systemd and the reader get it.

   ```sh
   sudo sh -c 'systemd-ask-password -n "Password of the vault:" | systemd-creds encrypt --name=vault-password - /var/lib/assistant-kdbx/password.cred'
   sudo systemctl restart assistant-kdbx.socket assistant-kdbx-bot.socket
   ```

2. In the assistant's app, add a plugin from the folder `/etc/assistant-kdbx/plugin`.

After a new password of the vault: the first command again, then `sudo systemctl stop assistant-kdbx.service`. The next request starts it.

`journalctl -u assistant-kdbx` says what was allowed and given, and when. `journalctl -u assistant-kdbx-copy` says why the copy is old.

## Remove

Remove the plugin in the assistant's app, then the folder of the module, then `/var/lib/assistant-kdbx`.
