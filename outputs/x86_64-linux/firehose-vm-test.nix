{ inputs, ... }:
let
  inherit (inputs.nixpkgs) lib;

  testVm = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };
    modules = [
      "${inputs.nixpkgs}/nixos/modules/virtualisation/qemu-vm.nix"
      ../../modules/firehose.nix
      {
        networking.hostName = "firehose-vm-test";
        system.stateVersion = "27.05";
        services.botStack.secretsDir = "/run/bot-secrets";
        services.botStack.feed.advertisedHost = "feed.test";
        services.botStack.grafana.address = "0.0.0.0";
        services.bot.gatewayDiscord.enable = false;
        services.bot.gatewayTwitch.enable = false;
        services.bot.firehose.settings.maxChannels = 20;
        services.bot.settings.discordApplicationId = "100000000000000000";
        users.users.root.password = "test";
        services.openssh = {
          enable = true;
          settings = {
            PasswordAuthentication = lib.mkForce true;
            PermitRootLogin = "yes";
          };
        };
        virtualisation = {
          memorySize = 6144;
          cores = 4;
          diskSize = 16384;
          graphics = false;
          sharedDirectories.bot-secrets = {
            source = "/tmp/bot-secrets";
            target = "/run/bot-secrets";
          };
          forwardPorts = [
            {
              from = "host";
              host.port = 2222;
              guest.port = 22;
            }
            {
              from = "host";
              host.port = 3300;
              guest.port = 3000;
            }
          ];
        };
      }
    ];
  };
in
{
  flake.nixosConfigurations.firehose-vm-test = testVm;

  flake.nixosConfigurations.firehose-vm-test-discord = testVm.extendModules {
    modules = [
      {
        services.bot.gatewayDiscord.enable = lib.mkForce true;
        services.bot.gatewayDiscord.environmentFile = "/run/bot-secrets/bot.env";
        services.bot.worker.enable = lib.mkForce false;
        services.bot.firehose.enable = lib.mkForce false;
      }
    ];
  };
}
