{ config, inputs, ... }:
{
  flake.nixosConfigurations.cloud = config.mylib.nixosSystem {
    modules = [
      inputs.disko.nixosModules.disko
      ../../modules/server
      ../../modules/firehose.nix
      ../../hosts/cloud
    ];
  };
}
