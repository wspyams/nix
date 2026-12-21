{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user home;
in
{
  config = lib.mkIf config.modules.desktop.gaming.enable {
    environment.systemPackages = [
      (pkgs.vodka.override { nvidia = config.hardware.nvidia.package; })
      (pkgs.makeDesktopItem {
        name = "vodka";
        desktopName = "VODKA";
        exec = "vodka";
        categories = [ "Game" ];
      })
      (pkgs.makeDesktopItem {
        name = "vodka-gta6";
        desktopName = "GTA VI (VODKA)";
        exec = "vodka --play";
        categories = [ "Game" ];
      })
    ];

    hjem.users.${user}.xdg.config.files."vodka/linux.env".text = lib.toShellVars {
      LARP_GAME_EXE = "${home}/Documents/Games/gta6";
      LARP_DISPLAY_MODE = "borderless";
      LARP_FRAME_RATE = 60;
      LARP_SKIP_INTRO = 1;
      LARP_UPSCALER = "dlss";
      LARP_UPSCALER_SCALE = "0.58"; # DLSS "balanced"
      LARP_FRAME_GENERATION = "2x";
      LARP_REFLEX = "boost";
      LARP_TEXTURE_DETAIL = "1 level down";
    };
  };
}
