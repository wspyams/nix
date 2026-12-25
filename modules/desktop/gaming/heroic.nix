{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;
in
{
  config = lib.mkIf config.modules.desktop.gaming.enable {
    hjem.users.${user}.packages = [ pkgs.nixpaks.heroic ];
  };
}
