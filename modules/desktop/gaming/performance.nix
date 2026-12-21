{ config, lib, ... }:
{
  config = lib.mkIf config.modules.desktop.gaming.enable {
    programs.gamemode = {
      enable = true;
      settings.general = {
        renice = 10;
        disable_splitlock = 0;
      };
    };
  };
}
