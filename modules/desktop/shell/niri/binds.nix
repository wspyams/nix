# Keybinds. docs/keybinds.md has the table; update it with this file.
{ ... }:
{
  modules.desktop.niri.sections.binds = ''
    screenshot-path "~/Pictures/Screenshots/Screenshot_%Y-%m-%d_%H-%M-%S.png"

    binds {
        // overview
        Mod+Slash { toggle-overview; }
        Mod+Tab { toggle-overview; }
        Mod+Shift+Slash { show-hotkey-overlay; }

        // apps
        Mod+Return hotkey-overlay-title="Terminal" { spawn "kitty"; }
        Mod+Shift+Return hotkey-overlay-title="Big terminal" { spawn "kitty" "-o" "font_size=24" "-o" "window_margin_width=20"; }
        Mod+Shift+M hotkey-overlay-title="System monitor" { spawn "kitty" "--app-id" "btop" "-e" "btop"; }
        Mod+E hotkey-overlay-title="Files" { spawn "nemo"; }
        Mod+B hotkey-overlay-title="Browser" { spawn "helium"; }
        Mod+Shift+D hotkey-overlay-title="DaVinci Resolve" { spawn "davinci-resolve"; }
        Mod+Z hotkey-overlay-title="Zoom the screen" { spawn "woomer-toggle"; }

        // shell
        Mod+Space hotkey-overlay-title="Launcher" { spawn "noctalia" "msg" "panel-toggle" "launcher"; }
        Mod+S hotkey-overlay-title="Control center" { spawn "noctalia" "msg" "panel-toggle" "control-center"; }
        Mod+Shift+C hotkey-overlay-title="Clipboard history" { spawn "noctalia" "msg" "panel-toggle" "clipboard"; }
        Mod+Shift+Q hotkey-overlay-title="Power menu" { spawn "noctalia" "msg" "panel-toggle" "session"; }

        // window actions
        Mod+Q { close-window; }
        Mod+Backspace { close-window; }
        Mod+F { expand-column-to-available-width; }
        Mod+Shift+F { maximize-column; }
        Mod+Ctrl+F { fullscreen-window; }
        Mod+C { center-column; }
        Mod+V { toggle-window-floating; }
        Mod+Shift+V { switch-focus-between-floating-and-tiling; }
        Mod+T { toggle-column-tabbed-display; }

        // focus keys
        Mod+Left { focus-column-left; }
        Mod+Right { focus-column-right; }
        Mod+Up { focus-window-or-workspace-up; }
        Mod+Down { focus-window-or-workspace-down; }
        Mod+H { focus-column-left; }
        Mod+L { focus-column-right; }
        Mod+J { focus-window-or-workspace-down; }
        Mod+K { focus-window-or-workspace-up; }
        Mod+Home { focus-column-first; }
        Mod+End { focus-column-last; }
        Mod+P { focus-monitor-previous; }
        Mod+N { focus-monitor-next; }
        Mod+Shift+H { focus-monitor-left; }
        Mod+Shift+J { focus-monitor-down; }
        Mod+Shift+K { focus-monitor-up; }
        Mod+Shift+L { focus-monitor-right; }

        // move windows
        Mod+Ctrl+Left { move-column-left; }
        Mod+Ctrl+Right { move-column-right; }
        Mod+Ctrl+Up { move-window-up-or-to-workspace-up; }
        Mod+Ctrl+Down { move-window-down-or-to-workspace-down; }
        Mod+Ctrl+H { move-column-left; }
        Mod+Ctrl+L { move-column-right; }
        Mod+Ctrl+J { move-window-down-or-to-workspace-down; }
        Mod+Ctrl+K { move-window-up-or-to-workspace-up; }
        Mod+Ctrl+Home { move-column-to-first; }
        Mod+Ctrl+End { move-column-to-last; }
        Mod+Shift+Ctrl+Left { move-column-to-monitor-left; }
        Mod+Shift+Ctrl+Right { move-column-to-monitor-right; }
        Mod+Shift+Ctrl+Up { move-column-to-monitor-up; }
        Mod+Shift+Ctrl+Down { move-column-to-monitor-down; }
        Mod+Shift+Ctrl+H { move-column-to-monitor-left; }
        Mod+Shift+Ctrl+J { move-column-to-monitor-down; }
        Mod+Shift+Ctrl+K { move-column-to-monitor-up; }
        Mod+Shift+Ctrl+L { move-column-to-monitor-right; }

        // workspaces
        Mod+Page_Up { focus-workspace-up; }
        Mod+Page_Down { focus-workspace-down; }
        Mod+U { focus-workspace-down; }
        Mod+I { focus-workspace-up; }
        Mod+Ctrl+Page_Up { move-column-to-workspace-up; }
        Mod+Ctrl+Page_Down { move-column-to-workspace-down; }
        Mod+Ctrl+U { move-column-to-workspace-down; }
        Mod+Ctrl+I { move-column-to-workspace-up; }
        Mod+Shift+Up { move-workspace-up; }
        Mod+Shift+Down { move-workspace-down; }
        Mod+1 { focus-workspace 1; }
        Mod+2 { focus-workspace 2; }
        Mod+3 { focus-workspace 3; }
        Mod+4 { focus-workspace 4; }
        Mod+5 { focus-workspace 5; }
        Mod+6 { focus-workspace 6; }
        Mod+7 { focus-workspace 7; }
        Mod+8 { focus-workspace 8; }
        Mod+9 { focus-workspace 9; }
        Mod+Shift+1 { move-column-to-workspace 1; }
        Mod+Shift+2 { move-column-to-workspace 2; }
        Mod+Shift+3 { move-column-to-workspace 3; }
        Mod+Shift+4 { move-column-to-workspace 4; }
        Mod+Shift+5 { move-column-to-workspace 5; }
        Mod+Shift+6 { move-column-to-workspace 6; }
        Mod+Shift+7 { move-column-to-workspace 7; }
        Mod+Shift+8 { move-column-to-workspace 8; }
        Mod+Shift+9 { move-column-to-workspace 9; }

        // columns
        Mod+Comma { consume-window-into-column; }
        Mod+Period { expel-window-from-column; }
        Mod+BracketLeft { consume-or-expel-window-left; }
        Mod+BracketRight { consume-or-expel-window-right; }
        Mod+W { switch-preset-column-width; }
        Mod+Shift+W { switch-preset-window-height; }

        // resize windows
        Mod+Minus { set-column-width "-10%"; }
        Mod+Equal { set-column-width "+10%"; }
        Mod+Shift+Minus { set-window-height "-10%"; }
        Mod+Shift+Equal { set-window-height "+10%"; }

        // mouse wheel actions
        Mod+WheelScrollDown cooldown-ms=150 { focus-workspace-down; }
        Mod+WheelScrollUp cooldown-ms=150 { focus-workspace-up; }
        Mod+Ctrl+WheelScrollDown cooldown-ms=150 { move-column-to-workspace-down; }
        Mod+Ctrl+WheelScrollUp cooldown-ms=150 { move-column-to-workspace-up; }
        Mod+WheelScrollRight { focus-column-right; }
        Mod+WheelScrollLeft { focus-column-left; }
        Mod+Ctrl+WheelScrollRight { move-column-right; }
        Mod+Ctrl+WheelScrollLeft { move-column-left; }

        // screenshots
        Mod+Ctrl+R { screenshot; }
        Mod+Ctrl+M { screenshot-screen; }
        Mod+Ctrl+W { screenshot-window; }
        Mod+Shift+S hotkey-overlay-title="Screenshot a region and annotate it" { spawn "noctalia" "msg" "screenshot-region" "--annotate"; }
        Print hotkey-overlay-title="Screenshot this monitor and annotate it" { spawn "noctalia" "msg" "screenshot-fullscreen" "--annotate"; }

        // session
        // Works while locked, so it brings a new lock screen up if Noctalia died and left Niri's red one.
        Mod+Alt+L allow-when-locked=true hotkey-overlay-title="Lock the screen" { spawn "noctalia" "msg" "session" "lock"; }
        Mod+Shift+O hotkey-overlay-title="Turn the side monitor on or off" { spawn "niri-toggle-side-output"; }
        Mod+Shift+E { quit; }
        Ctrl+Alt+Delete { quit; }
        Mod+Shift+P { power-off-monitors; }
        Mod+Escape allow-inhibiting=false { toggle-keyboard-shortcuts-inhibit; }

        // media keys
        XF86AudioRaiseVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-up"; }
        XF86AudioLowerVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-down"; }
        XF86AudioMute allow-when-locked=true { spawn "noctalia" "msg" "volume-mute"; }
        XF86AudioMicMute allow-when-locked=true { spawn "noctalia" "msg" "mic-mute"; }
        XF86AudioPlay allow-when-locked=true { spawn "noctalia" "msg" "media" "toggle"; }
        XF86AudioPrev allow-when-locked=true { spawn "noctalia" "msg" "media" "previous"; }
        XF86AudioNext allow-when-locked=true { spawn "noctalia" "msg" "media" "next"; }
        XF86MonBrightnessUp { spawn "noctalia" "msg" "brightness-up"; }
        XF86MonBrightnessDown { spawn "noctalia" "msg" "brightness-down"; }
    }
  '';
}
