{
  config,
  inputs,
  pkgs,
  ...
}:
{
  # The cache has the NVIDIA module only for the generic kernels, and only as nvidiaPackages.latest
  boot.kernelPackages =
    inputs.nix-cachyos-kernel.legacyPackages.${pkgs.stdenv.hostPlatform.system}.linuxPackages-cachyos-latest;
  hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.latest;
  boot.kernelModules = [ "ntsync" ];

  modules.desktop.gaming.scx.enable = true;

  nix.settings = {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };
}
