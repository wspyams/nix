{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.modules.remote-builders;
in
{
  options.modules.remote-builders = {
    enable = lib.mkEnableOption "building on another machine over SSH";
    hostName = mkOption {
      type = types.str;
      example = "builder.example.org";
      description = "Name or address of the builder.";
    };
    publicHostKey = mkOption {
      type = types.str;
      example = "ssh-ed25519 AAAA...";
      description = "The builder's public SSH host key.";
    };
    sshUser = mkOption {
      type = types.str;
      example = "nix-remote";
      description = ''
        Account on the builder, made for this purpose and never root: whoever controls this machine
        can log in as it.
      '';
    };
    sshKey = mkOption {
      type = types.externalPath;
      example = "/run/agenix/remote-builder-key";
      description = ''
        Path of the private key for that account. It has no passphrase, only root can read it, and it
        is used for nothing else. Never this machine's SSH host key.
      '';
    };
    maxJobs = mkOption {
      type = types.ints.positive;
      description = "Builds the builder runs at the same time.";
    };
    speedFactor = mkOption {
      type = types.ints.positive;
      default = 1;
      description = "Speed relative to other builders; higher is preferred.";
    };
    supportedFeatures = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [
        "big-parallel"
        "kvm"
      ];
      description = "System features the builder has. A derivation that needs another one is not sent to it.";
    };
  };

  config = lib.mkIf cfg.enable {
    nix.distributedBuilds = true;
    nix.settings.builders-use-substitutes = true;
    nix.buildMachines = [
      {
        inherit (cfg)
          hostName
          sshUser
          sshKey
          maxJobs
          speedFactor
          supportedFeatures
          ;
        inherit (pkgs.stdenv.hostPlatform) system;
        protocol = "ssh-ng";
      }
    ];
    programs.ssh.knownHosts.${cfg.hostName}.publicKey = cfg.publicHostKey;
  };
}
