{ config, lib, ... }:
{
  config = lib.mkIf config.services.hardware.openrgb.enable {
    systemd.services.openrgb.serviceConfig = {
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      NoNewPrivileges = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictNamespaces = true;
      RestrictSUIDSGID = true;
      LockPersonality = true;
      IPAddressAllow = "localhost";
      IPAddressDeny = "any";
    };
  };
}
