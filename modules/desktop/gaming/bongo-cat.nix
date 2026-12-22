{
  config,
  lib,
  pkgs,
  ...
}:
let
  python = pkgs.python3.withPackages (ps: [
    ps.evdev
    ps.inotify-simple
  ]);
in
{
  options.modules.desktop.gaming.bongoCat.enable = lib.mkEnableOption ''
    bongo-keys, a service that tells the user at the seat, and so Bongo Cat, that a key
    or mouse button was pressed, but not which one'';

  config =
    lib.mkIf (config.modules.desktop.gaming.enable && config.modules.desktop.gaming.bongoCat.enable)
      {
        hardware.uinput.enable = true;

        # not extraRules: `uaccess` only works before 73-seat-late.rules
        services.udev.packages = [
          (pkgs.writeTextDir "lib/udev/rules.d/70-bongo-keys.rules" ''
            ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event*", DEVPATH=="/devices/virtual/input/*", ATTRS{name}=="bongo-keys", TAG+="uaccess", ENV{LIBINPUT_IGNORE_DEVICE}="1"
          '')
        ];

        systemd.services.bongo-keys = {
          description = "Key presses and clicks for Bongo Cat, without saying which";
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "exec";
            ExecStart = "${python}/bin/python3 -I ${./bongo-cat/bongo-keys.py}";
            Restart = "on-failure";
            RestartSec = 2;

            DynamicUser = true;
            SupplementaryGroups = [
              "input"
              "uinput"
            ];
            DevicePolicy = "closed";
            DeviceAllow = [
              "char-input r"
              "/dev/uinput rw"
            ];

            PrivateNetwork = true;
            RestrictAddressFamilies = "none";
            IPAddressDeny = "any";
            LimitCORE = 0;

            CapabilityBoundingSet = "";
            LockPersonality = true;
            MemoryDenyWriteExecute = true;
            PrivateIPC = true;
            PrivateUsers = true;
            ProcSubset = "pid";
            ProtectClock = true;
            ProtectControlGroups = true;
            ProtectHome = true;
            ProtectHostname = true;
            ProtectKernelLogs = true;
            ProtectKernelModules = true;
            ProtectKernelTunables = true;
            ProtectProc = "invisible";
            RestrictNamespaces = true;
            RestrictRealtime = true;
            SystemCallArchitectures = "native";
            SystemCallFilter = [
              "@system-service"
              "~@privileged @resources"
            ];
            UMask = "0077";
          };
        };
      };
}
