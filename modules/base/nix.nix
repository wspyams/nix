{ inputs, lib, ... }:
let
  GiB = 1024 * 1024 * 1024;
in
{
  imports = [ inputs.lix.nixosModules.default ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.lix.systems"
      "https://afnix-hydra.s3-bulk-web.afnix.fr/"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.lix.systems:aBnZUw8zA7H35Cz2RyKFVs3H4PlGTLawyY5KRbvJR8o="
      "afnix:oqt801y+IwJ09XRtNDQYCKb7zuCw9DQXQk8fDWPkwxM="
    ];

    min-free = lib.mkDefault (50 * GiB);
    max-free = lib.mkDefault (100 * GiB);
  };

  nix.registry.nixpkgs.flake = inputs.nixpkgs;

  programs.tack.enable = true;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  systemd.services.nix-gc = {
    startLimitIntervalSec = 6 * 60 * 60;
    startLimitBurst = 5;
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = "10min";
    };
  };
  nix.optimise.automatic = true;
}
