{ config, ... }:
let
  mkSystem =
    modules:
    config.mylib.nixosSystem {
      modules = [
        ../../modules/base
        ../../modules/desktop
        ../../hosts/home
      ]
      ++ modules;
    };
in
{
  flake.nixosConfigurations = {
    home = mkSystem [
      ../../modules/eac/boot-entry.nix
      ../../modules/gaming-kernel.nix
    ];
    home-eac = mkSystem [ ../../modules/eac/kernel.nix ];
  };
}
