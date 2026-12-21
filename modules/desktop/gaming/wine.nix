{
  config,
  lib,
  pkgs,
  ...
}:
{
  config = lib.mkIf config.modules.desktop.gaming.enable {
    environment.systemPackages = [
      pkgs.wineWow64Packages.stable
      pkgs.winetricks
    ];
  };
}
