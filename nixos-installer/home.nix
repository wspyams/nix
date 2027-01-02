{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations.installer = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";

    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"

      (
        { pkgs, lib, ... }:
        {
          isoImage.contents = [
            {
              source = self.outPath;
              target = "/nixos-config";
            }
          ];

          networking.hostName = "installer";

          boot.zfs.forceImportRoot = false;
          system.stateVersion = "26.05";

          nix.settings.experimental-features = [
            "nix-command"
            "flakes"
            "pipe-operators" # the ISO has CppNix; Lix says pipe-operator
          ];

          environment.systemPackages = [
            pkgs.disko
            pkgs.gh
            pkgs.git
            pkgs.sbctl
          ];

          services.openssh.settings.KexAlgorithms = [
            "mlkem768x25519-sha256"
            "mlkem768nistp256-sha256"
            "sntrup761x25519-sha512"
            "sntrup761x25519-sha512@openssh.com"
          ];

          services.getty.autologinUser = lib.mkForce "root";
          users.motd = ''

            ▷ NixOS installer for this flake

            The flake lives at /iso/nixos-config.
            How to install: less /iso/nixos-config/docs/install.md
          '';
        }
      )
    ];
  };
}
