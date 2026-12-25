# Keybinds

Mod is Super. Mod+Shift+/ shows the most important ones on screen. They are set in
[`modules/desktop/shell/niri/binds.nix`](../modules/desktop/shell/niri/binds.nix): change this table with that file.

## Apps and shell

| Keys             | Action                                                                               |
| ---------------- | ------------------------------------------------------------------------------------ |
| Mod+Return       | Kitty                                                                                |
| Mod+Shift+Return | Kitty with large text                                                                |
| Mod+Shift+M      | btop in Kitty (so does a click on the CPU, memory or temperature reading in the bar) |
| Mod+E            | Nemo                                                                                 |
| Mod+B            | Helium                                                                               |
| Mod+Shift+D      | DaVinci Resolve                                                                      |
| Mod+Z            | Zoom the main monitor (woomer), and again to stop                                    |
| Mod+Space        | Launcher                                                                             |
| Mod+S            | Control center                                                                       |
| Mod+Shift+C      | Clipboard history                                                                    |
| Mod+Shift+Q      | Power menu: lock, log out, suspend, reboot, shut down                                |
| Mod+/ or Mod+Tab | Overview                                                                             |
| Mod+Shift+/      | Keybind help                                                                         |
| Alt+Tab          | Recent windows (Niri's default)                                                      |

## Windows and columns

| Keys                        | Action                                              |
| --------------------------- | --------------------------------------------------- |
| Mod+Q, Mod+Backspace        | Close the window                                    |
| Mod+F                       | Widen the column to the free space                  |
| Mod+Shift+F                 | Maximize the column                                 |
| Mod+Ctrl+F                  | Fullscreen                                          |
| Mod+C                       | Center the column                                   |
| Mod+V                       | Float or tile the window                            |
| Mod+Shift+V                 | Move focus between floating and tiled windows       |
| Mod+T                       | Tabbed column                                       |
| Mod+W, Mod+Shift+W          | Next preset width, next preset height               |
| Mod+- and Mod+=             | Column 10% narrower, 10% wider                      |
| Mod+Shift+- and Mod+Shift+= | Window 10% shorter, 10% taller                      |
| Mod+, and Mod+.             | Pull a window into the column, push one out         |
| Mod+[ and Mod+]             | Move the window into or out of the column, sideways |

## Focus and movement

| Keys                                   | Action                                               |
| -------------------------------------- | ---------------------------------------------------- |
| Mod+arrows, Mod+H J K L                | Focus column or window; up and down cross workspaces |
| Mod+Home, Mod+End                      | First or last column                                 |
| Mod+Ctrl+arrows, Mod+Ctrl+H J K L      | Move the column or window                            |
| Mod+Ctrl+Home, Mod+Ctrl+End            | Move the column to the start or end                  |
| Mod+Shift+H J K L                      | Focus the monitor in that direction                  |
| Mod+P, Mod+N                           | Previous or next monitor                             |
| Mod+Shift+Ctrl+arrows or H J K L       | Move the column to that monitor                      |
| Mod+1 … Mod+9                          | Go to the workspace                                  |
| Mod+Shift+1 … Mod+Shift+9              | Move the column to the workspace                     |
| Mod+PageUp/PageDown, Mod+I/U           | Workspace up or down                                 |
| Mod+Ctrl+PageUp/PageDown, Mod+Ctrl+I/U | Move the column one workspace up or down             |
| Mod+Shift+Up, Mod+Shift+Down           | Reorder the workspace                                |
| Mod+wheel                              | Workspace up or down; sideways: column               |
| Mod+Ctrl+wheel                         | The same, taking the column along                    |

## Screenshots, session and media

| Keys                         | Action                                                                                 |
| ---------------------------- | -------------------------------------------------------------------------------------- |
| Print                        | This monitor, into Noctalia's annotation editor                                        |
| Mod+Shift+S                  | A region, into the annotation editor                                                   |
| Mod+Ctrl+R, M, W             | Niri's own region, monitor and window screenshots                                      |
| Mod+Alt+L                    | Lock. Also works on a [locked screen](desktop.md#if-the-lock-screen-does-not-let-you-in)                                        |
| Mod+Shift+O                  | Side monitor on or off                                                                 |
| Mod+Shift+P                  | Monitors off until the next input                                                      |
| Mod+Escape                   | Stop or allow apps grabbing the shortcuts                                              |
| Mod+Shift+E, Ctrl+Alt+Delete | Log out, after a confirmation                                                          |
| Volume, mute, mic mute       | Noctalia, with an on-screen display. Work while locked                                 |
| Play, previous, next         | The active player, through Noctalia. Work while locked                                 |
| Brightness                   | `noctalia msg brightness-*`. Does nothing on these monitors: they have no backlight |

All screenshots are saved in `~/Pictures/Screenshots`.
