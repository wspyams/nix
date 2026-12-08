{ myvars, ... }:
let
  inherit (myvars.displays) main;
in
{
  modules.desktop.niri.sections.rules = ''
    window-rule {
        geometry-corner-radius 8
        clip-to-geometry true
    }
    window-rule {
        match is-active=false
        opacity 0.97
    }

    window-rule {
        match app-id="^kitty$"
        default-column-width { proportion 0.3333; }
    }
    window-rule {
        match app-id="^mpv$"
        match app-id=r"^com\.chatterino\.chatterino$"
        // btop in Kitty: it needs 80 columns, which a third of the side monitor does not have.
        match app-id="^btop$"
        default-column-width { proportion 0.5; }
    }
    window-rule {
        match app-id="firefox$" title="^Picture-in-Picture$"
        match app-id="helium$" title="^Picture-in-Picture$"
        match app-id=r"org\.gnome\.Nautilus$" title="^Open File$"
        match app-id=r"org\.gnome\.Nautilus$" title="^Select Export Location$"
        open-floating true
    }
    window-rule {
        match app-id=r"^dev\.noctalia\.Noctalia$"
        open-floating true
        default-column-width { fixed 1080; }
        default-window-height { fixed 920; }
    }

    window-rule {
        match app-id=r"^org\.keepassxc\.KeePassXC$"
        block-out-from "screen-capture"
    }

    window-rule {
        match app-id="gamescope"
        match app-id="[Ss]ober"
        match app-id="fortniteclient-win64-shipping.exe"
        open-fullscreen true
        open-on-output "${main.output}"
        open-focused true
    }

    // Noctalia asks for blur behind its surfaces. They are opaque here, so it would only show as
    // coloured pixels at the rounded corners.
    layer-rule {
        match namespace="^noctalia-"
        background-effect {
            blur false
        }
    }

    debug {
        // Lets a click on a notification or tray icon raise its window: Discord and other Electron
        // apps ask for focus with a token that Niri otherwise ignores.
        honor-xdg-activation-with-invalid-serial
    }
  '';
}
