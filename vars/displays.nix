{ lib, ... }:
{
  options.displays = lib.mkOption {
    type = with lib.types; attrsOf (attrsOf (either int str));
    description = "Monitors: connector, mode and position in the layout.";
    default = {
      main = {
        output = "DP-2";
        mode = "2560x1440@300.000";
        x = 0;
        y = 0;
      };
      side = {
        output = "HDMI-A-1";
        mode = "1920x1080@60.000";
        x = 2560;
        y = 0;
      };
    };
  };
}
