{ inputs, ... }:
{
  imports = [ "${inputs.nixpkgs}/nixos/modules/profiles/qemu-guest.nix" ];

  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200"
  ];
  services.qemuGuest.enable = true;
}
