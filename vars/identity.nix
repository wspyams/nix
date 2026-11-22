{ lib, config, ... }:
{
  options.identity = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "yamil";
      description = "Primary login user; owns the hjem-managed $HOME.";
    };

    home = lib.mkOption {
      type = lib.types.str;
      default = "/home/${config.identity.user}";
      description = "Home directory of the primary user.";
    };

    repo = lib.mkOption {
      type = lib.types.str;
      default = "${config.identity.home}/nixos";
      description = "Working tree of this flake, used by nh and the justfile.";
    };

    remote = lib.mkOption {
      type = lib.types.str;
      default = "https://github.com/wspyams/nix";
      description = "GitHub repo of this flake (private), which unattended upgrades build from.";
    };

    secretsRepo = lib.mkOption {
      type = lib.types.str;
      default = "${config.identity.home}/nix-secrets";
      description = "Working tree of the private secrets repo, pinned as inputs.secrets.";
    };
  };
}
