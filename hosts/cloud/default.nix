{ myvars, ... }:
{
  imports = [
    ../../modules/headless-recovery.nix
    ./disko.nix
    ./secrets.nix
    ./networking.nix
    ./bot.nix
  ];

  networking.hostName = "cloud";
  system.stateVersion = "26.05";

  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    efiInstallAsRemovable = true;
  };

  nix.settings = {
    min-free = 5 * 1024 * 1024 * 1024;
    max-free = 10 * 1024 * 1024 * 1024;
  };

  # The kernel's default. 180, as in modules/base/zram.nix, is untested with ClickHouse and Postgres.
  boot.kernel.sysctl."vm.swappiness" = 60;

  users.users.${myvars.identity.user}.openssh.authorizedKeys.keys = myvars.servers.cloud.loginKeys;
}
