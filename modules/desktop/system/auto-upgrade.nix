{ config, myvars, ... }:
{
  system.autoUpgrade = {
    enable = true;
    flake = "git+${myvars.identity.remote}?ref=main#${config.networking.hostName}";
    operation = "boot";
    upgrade = false;
    dates = "Sun 05:00";
    randomizedDelaySec = "15min";
  };
}
