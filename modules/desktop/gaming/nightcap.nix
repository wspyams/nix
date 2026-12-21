{
  config,
  inputs,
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
    hjem.users.${user}.packages = [
      inputs.nightcap-mac.packages.${pkgs.stdenv.hostPlatform.system}.nightcap-mac
    ];
  };
}
