{ lib, config, ... }:
{
  options.identity = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "yamil";
      description = "Primary login user";
    };

    home = lib.mkOption {
      type = lib.types.str;
      default = "/home/${config.identity.user}";
      description = "Home directory of the primary user";
    };

    repo = lib.mkOption {
      type = lib.types.str;
      default = "${config.identity.home}/nixos";
      description = "Working tree of this flake";
    };

    remote = lib.mkOption {
      type = lib.types.str;
      default = "https://github.com/wspyams/nix";
      description = "GitHub repository of this flake";
    };

    secretsRepo = lib.mkOption {
      type = lib.types.str;
      default = "${config.identity.home}/nix-secrets";
      description = "Working tree of the secrets repository";
    };
  };
}
