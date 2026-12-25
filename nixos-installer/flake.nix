{
  description = "Installer ISOs for the desktop and the server";

  outputs =
    { self }:
    let
      main = import ../lib/sub-flake.nix self;
      iso = name: main.nixosConfigurations.${name}.config.system.build.isoImage;
    in
    {
      nixosConfigurations = {
        home = main.nixosConfigurations.installer;
        cloud = main.nixosConfigurations.cloud-installer;
      };
      packages.x86_64-linux = rec {
        home = iso "installer";
        cloud = iso "cloud-installer";
        default = home;
      };
    };
}
