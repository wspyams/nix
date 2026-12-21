{ lib, mylib, ... }:
{
  imports = mylib.scanPaths ./.;

  options.modules.desktop.gaming.enable =
    lib.mkEnableOption "games, their launchers and the system settings for them";
}
