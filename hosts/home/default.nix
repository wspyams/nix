{ inputs, ... }:
{
  imports = [
    inputs.disko.nixosModules.disko
    ./disko.nix
    ../../modules/watchdog.nix
  ];

  networking.hostName = "home";
  hardening.ssh.tailnetOnly = true;

  modules.desktop.gaming = {
    enable = true;
    bongoCat.enable = true;
  };

  system.stateVersion = "26.05";
}
