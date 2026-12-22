{ lib, pkgs, ... }:
{
  # Without kernel.panic, a panic would hang for ever.
  imports = [ ./watchdog.nix ];

  # Not from the start: an oops at boot would then reboot in a loop, before SSH is up.
  systemd.services.panic-on-oops = {
    description = "Panic, and so reboot, on a kernel oops";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe' pkgs.procps "sysctl"} -w kernel.panic_on_oops=1";
    };
  };
  systemd.timers.panic-on-oops = {
    description = "Arm the panic on a kernel oops";
    wantedBy = [ "timers.target" ];
    timerConfig.OnBootSec = "5min";
  };

  systemd.enableEmergencyMode = false;
}
