{ config, lib, ... }:
let
  cfg = config.hardening;
in
{
  options.hardening.declarativeUsers = lib.mkEnableOption ''
    passwords that come only from this configuration, with root's locked.
    Read docs/hardening/off-by-default.md first: booting an older generation does not undo a lockout'';

  config = lib.mkMerge [
    {
      security.sudo.execWheelOnly = true;
      nix.settings.allowed-users = [ "@wheel" ];
    }

    (lib.mkIf cfg.declarativeUsers {
      # without a declared password, root gets "!"
      users.mutableUsers = false;
    })
  ];
}
