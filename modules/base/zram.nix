{ config, lib, ... }:
{
  options.modules.zram.enable =
    lib.mkEnableOption "Linux kernel module that creates a compressed block device directly in RAM"
    // {
      default = true;
    };

  config = lib.mkIf config.modules.zram.enable {
    zramSwap = {
      enable = true;
      memoryPercent = 50;
    };

    boot.kernel.sysctl = lib.mapAttrs (_: lib.mkDefault) {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
      "vm.watermark_boost_factor" = 0;
      "vm.watermark_scale_factor" = 125;
    };
  };
}
