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
    hjem.users.${user} = {
      packages = [ pkgs.wheelwizard ];
      xdg.config.files."CT-MKWII/config.json".text = builtins.toJSON {
        DolphinLocation = "${pkgs.dolphin-emu}/bin/dolphin-emu";
        UserFolderPath = "${home}/.local/share/dolphin-emu";
        GameLocation = "${home}/Games/mkw.wbfs";
      };
    };
  };
}
