{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  slssteam = inputs.sls-steam.packages.${pkgs.stdenv.hostPlatform.system}.sls-steam;
in
{
  config = lib.mkIf config.modules.desktop.gaming.enable {
    environment.systemPackages = [ slssteam ];

    programs.steam = {
      enable = true;
      protontricks.enable = true;
      extraCompatPackages = [ pkgs.proton-ge-bin ];

      package = pkgs.nixpaks.steam.override {
        extraEnv = {
          LD_AUDIT = "${slssteam}/SLSsteam.so";
        };
      };
    };
    programs.gamescope = {
      enable = true;
      capSysNice = true;
    };
  };
}
