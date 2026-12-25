---
name: desktop
description: Change the Niri and Noctalia desktop safely - keybinds, window rules, monitors, bar, launcher, idle and lock, theming, autostart - or find out why a change does not show. Use for anything the user sees in the session.
---

# Change the desktop

`docs/desktop.md` has the files and how to get back in when the lock screen fails. Read it first. The keybinds are in `docs/keybinds.md`: update that table with
`binds.nix`.

- The configs are built by Nix and linked from the store, so **an edit shows only after `just apply`**, which is the user's to run.
- Check key names against the pinned versions of Niri and Noctalia. Old configs from the web often do not apply.
- Monitors come from `vars/displays.nix`. Do not write an output name anywhere else.
- Keybinds, input, outputs, idle, lock screen and portals can cost the user their session. Say so, and how to undo it. Activating with `nh os boot` and a
  restart is safer than a live switch for those.

## Check

```sh
nix build --no-link .#checks.x86_64-linux.niri-config .#checks.x86_64-linux.noctalia-config
```

Both validate the generated file. That it parses does not mean that it looks right.

## If a change does not show

1. `readlink -f ~/.config/niri/config.kdl` and `~/.config/noctalia/config.toml`: is it the new build?
2. `~/.local/state/noctalia/settings.toml` wins over the Nix config. `noctalia config export` prints what is in force.
3. `journalctl --user -u noctalia -b`, and `niri validate` for the running config. Niri keeps the last good one if a new one does not parse.
4. Changed environment variables need a new login.

## Look at it

Ask before taking a screenshot: it shows whatever is open, and Niri also puts it in the clipboard. Prefer one window to the whole screen, save it outside the
user's folders, never upload it, and delete it afterwards.

Never test with commands that act on the live session: `niri msg action quit`, `power-off-monitors`, or locking the screen.
