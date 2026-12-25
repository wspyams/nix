# Desktop

How the session is built, how to change it, and how to get back in when the lock screen fails. The keys are in [keybinds.md](keybinds.md).

[Niri](https://github.com/niri-wm/niri) 26.04 is the compositor. [Noctalia](https://github.com/noctalia-dev/noctalia) 5.8.0 is everything around it: bar,
launcher, notifications, control center, lock screen, idle handling, power menu, wallpaper, on-screen displays, clipboard history, screenshots and the
polkit agent.

| What | Where |
| --- | --- |
| Niri config, by concern | [`modules/desktop/shell/niri/`](../modules/desktop/shell/niri): `input`, `outputs`, `layout`, `binds`, `rules`, `autostart` |
| Monitors | [`vars/displays.nix`](../vars/displays.nix) |
| Noctalia baseline | [`modules/desktop/shell/noctalia.nix`](../modules/desktop/shell/noctalia.nix) |
| Session environment | [`modules/desktop/shell/wayland.nix`](../modules/desktop/shell/wayland.nix) |
| Checks | `nix build .#checks.x86_64-linux.niri-config` and `.noctalia-config`; also `nix flake check`. |

Both configs are validated when they are built: an unknown key, a wrong value or a misspelled
`noctalia msg` command fails the rebuild, and `nix flake check`. `just check` and CI
build both.

## If the lock screen does not let you in

Stop at the first step that works.

1. A red screen means that Noctalia died while locked. Niri keeps the session locked. Press
   **Mod+Alt+L** for a new lock screen, then type the password. If nothing happens, Noctalia is not
   running because it crashed several times in a row: go to step 3.
2. Press **Ctrl+Alt+F3** and log in as `yamil`. Find the graphical session, the one on `tty1`, and
   unlock it:

   ```sh
   loginctl list-sessions
   loginctl unlock-session <id>
   ```

   Go back with **Ctrl+Alt+F1**. This needs a running Noctalia.

3. If Noctalia hangs, restart it from the same terminal, and lock again so that it takes over the
   locked screen:

   ```sh
   systemctl --user reset-failed noctalia
   systemctl --user restart noctalia
   WAYLAND_DISPLAY=wayland-1 noctalia msg session lock
   ```

   Then unlock as in step 2.

4. As a last resort end the session. Unsaved work is lost:

   ```sh
   loginctl terminate-session <id>
   ```

If the password is also refused on the text terminal, the problem is PAM or the password, not
Noctalia. Boot an older generation.

## How Noctalia starts

Once, as the systemd user unit `noctalia.service` (`programs.noctalia.systemd.enable`), which
`graphical-session.target` pulls in. Niri's config has no `spawn-at-startup`; do
not add one for Noctalia.

- `systemctl --user status noctalia` and `journalctl --user -u noctalia -b` show how it is doing.
- It restarts by itself after a crash, and when a rebuild changes its unit.
- Apps opened from the launcher run in their own units, so that restart does not close them.

## Changing Noctalia's settings

The baseline is in [`noctalia.nix`](../modules/desktop/shell/noctalia.nix). A host overrides single keys in its own module,
without `mkForce`; lists are replaced whole:

```nix
{ modules.desktop.noctalia.settings.idle.behavior.lock.timeout = 900; }
```

The settings window writes to `~/.local/state/noctalia/settings.toml`, and **that file wins over the
Nix config**. If a change here seems to do nothing, look there first. `noctalia config export` prints
the merged result, and deleting the file returns to the Nix config.

The key names for this version are in `docs/user` of the Noctalia source
(`nix build .#nixosConfigurations.home.pkgs.noctalia.src`). v4 configs do not apply.

## Locking

- The screen locks after 300 seconds without input, and the monitors turn off at 600. A video or
  another app that inhibits idle stops both; so does Caffeine in the control center.
- It also locks before every suspend. Noctalia holds a logind delay lock and lets the machine sleep
  once the lock screen is on every monitor.
- The password goes to `noctalia-pam-helper`, which asks PAM for the service named `login`. That name
  is compiled in. NixOS always defines `login`, so Noctalia needs no PAM entry of its own, but **any
  change to `security.pam.services.login` also changes the lock screen**. A second factor there, or
  `pam_faillock`, would apply to unlocking.

## Passwords and the clipboard

KeePassXC marks what it copies with `x-kde-passwordManagerHint`. Noctalia keeps marked copies out of
the history and drops them when KeePassXC closes. There is nothing to configure, and no setting to
exclude other apps by name. Two ways around it remain: `keepassxc-cli clip` calls `wl-copy` without
the mark, and text that you select and copy by hand in another app is ordinary text. Clear the history
from the clipboard panel or with `noctalia msg clipboard-clear`.

KeePassXC windows are black in screen sharing and in Noctalia's screenshots. Niri's interactive
screenshot (Mod+Ctrl+R) shows them, by Niri's design.

## What Noctalia does not do

These stay, because Noctalia does not do their job:

- `xwayland-satellite`: X11 apps. Niri starts it on demand.
- `wl-clipboard`: `wl-copy` and `wl-paste` for the terminal and Neovim.
- `gnome-keyring`: the Secret Service. It also holds the key that encrypts Noctalia's clipboard and
  notification history on disk.
- xdg-desktop-portal with the GNOME and GTK backends: screen sharing and file dialogs.
- The `dark-mode` user unit: it also sets the GTK theme. Noctalia's own colour-scheme sync is off, so
  there is one writer.
