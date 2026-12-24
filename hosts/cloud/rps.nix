{
  config,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.networking.rps;
in
{
  options.networking.rps = {
    enable = lib.mkEnableOption "Receive Packet Steering on one interface";
    interface = mkOption {
      type = types.str;
      example = "ens18";
      description = "The interface whose receive queues are spread.";
    };
    unit = mkOption {
      type = types.str;
      default = "rps-${cfg.interface}";
      defaultText = lib.literalExpression ''"rps-''${interface}"'';
      description = "Name of the systemd unit that sets it.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot.kernel.sysctl = {
      "net.core.rps_sock_flow_entries" = 32768;
      "net.core.netdev_budget" = 600;
      "net.core.netdev_budget_usecs" = 4000;
      "net.core.netdev_max_backlog" = 5000;
    };
    systemd.services.${cfg.unit} = {
      description = "Spread ${cfg.interface} receive work over every CPU (RPS)";
      wantedBy = [
        "multi-user.target"
        "systemd-networkd.service"
      ];
      after = [ "systemd-networkd.service" ];
      partOf = [ "systemd-networkd.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        for q in /sys/class/net/${cfg.interface}/queues/rx-*; do
          echo ff > "$q/rps_cpus"
          echo 32768 > "$q/rps_flow_cnt"
        done
      '';
    };
  };
}
