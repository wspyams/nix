{ config, lib, ... }:
{
  options.modules.desktop.gaming.scx.enable = lib.mkEnableOption ''
    Linux sched_ext CPU scheduler written in BPF and Rust that automatically prioritizes latency-sensitive
    tasks to reduce stuttering and improve responsiveness in gaming and interactive workloads'';

  config =
    lib.mkIf (config.modules.desktop.gaming.enable && config.modules.desktop.gaming.scx.enable)
      {
        services.scx-loader = {
          enable = true;
          config = {
            default_sched = "scx_lavd";
            default_mode = "Gaming";
          };
        };
      };
}
