{ config, lib, ... }:
let
  inherit (config.flake) nixosConfigurations;
  inherit (config.identity) user;
in
{
  perSystem =
    { pkgs, ... }:
    {
      checks = {
        nixpaks = pkgs.linkFarm "nixpaks" nixosConfigurations.home.pkgs.nixpaks;

        niri-config =
          nixosConfigurations.home.config.hjem.users.${user}.xdg.config.files."niri/config.kdl".source;

        noctalia-config = pkgs.linkFarm "noctalia-config-check" (
          lib.mapAttrs (_: host: host.config.modules.desktop.noctalia.configFile) {
            inherit (nixosConfigurations) home home-eac;
          }
        );
      };
    };
}
