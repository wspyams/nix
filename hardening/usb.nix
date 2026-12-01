{
  config,
  lib,
  myvars,
  ...
}:
{
  options.hardening.usbguard = lib.mkEnableOption "Blocking USB devices that aren't whitelisted";

  config = lib.mkIf config.hardening.usbguard {
    services.usbguard = {
      enable = true;
      presentDevicePolicy = "allow";
      insertedDevicePolicy = "apply-policy";
      implicitPolicyTarget = "block";
      IPCAllowedUsers = [
        "root"
        myvars.identity.user
      ];
    };
  };
}
