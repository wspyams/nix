{ inputs, ... }:
{
  imports = [ "${inputs.nixpkgs}/nixos/modules/profiles/minimal.nix" ];

  time.timeZone = "America/New_York";
  boot.tmp.cleanOnBoot = true;

  services.fstrim.enable = true;
}
