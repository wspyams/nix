{ ... }:
let
  crust = "#11111b";
  surface0 = "#313244";
  surface1 = "#45475a";
  mauve = "#cba6f7";
  blue = "#89b4fa";
in
{
  modules.desktop.niri.sections.layout = ''
    layout {
        gaps 4
        center-focused-column "never"
        background-color "${crust}"
        preset-column-widths {
            proportion 0.3333
            proportion 0.5
            proportion 0.6666
            proportion 1.0
        }
        preset-window-heights {
            proportion 0.5
            proportion 1.0
        }
        focus-ring {
            off
        }
        border {
            width 2
            active-gradient from="${mauve}" to="${blue}" angle=45
            inactive-gradient from="${surface0}" to="${surface0}"
        }
        shadow {
            on
            draw-behind-window true
            softness 20
            spread 3
            offset x=0 y=2
            color "#00000060"
        }
        tab-indicator {
            width 4
            gap 4
            active-gradient from="${mauve}" to="${blue}" angle=45
            inactive-gradient from="${surface1}" to="${surface1}"
        }
    }

    overview {
        backdrop-color "${crust}"
    }

    prefer-no-csd

    animations {
        window-open {
            duration-ms 150
            curve "ease-out-expo"
        }
        window-close {
            duration-ms 150
            curve "ease-out-quad"
        }
    }
  '';
}
