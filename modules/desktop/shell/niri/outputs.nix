{ myvars, ... }:
let
  inherit (myvars.displays) main side;
in
{
  modules.desktop.niri.sections.outputs = ''
    output "${main.output}" {
        mode "${main.mode}"
        scale 1
        position x=${toString main.x} y=${toString main.y}
        focus-at-startup
        variable-refresh-rate
    }

    output "${side.output}" {
        mode "${side.mode}"
        scale 1
        position x=${toString side.x} y=${toString side.y}
    }
  '';
}
