{ ... }:
{
  # cursor.hide-when-typing stays off: Niri's docs warn that it makes the view jump in Wine games
  # running as native Wayland clients.
  modules.desktop.niri.sections.input = ''
    input {
        keyboard {
            xkb {
                layout "us"
            }
        }
        touchpad {
            tap
            dwt
            natural-scroll
        }
        warp-mouse-to-focus
        focus-follows-mouse max-scroll-amount="0%"
        mod-key "Super"
    }
  '';
}
