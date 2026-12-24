{ config, lib, ... }:
let
  inherit (lib) mkOption types;
  cfg = config.networking.staticAddress;
in
{
  options.networking.staticAddress = {
    enable = lib.mkEnableOption "a static public address with a gateway outside its prefix";
    interface = mkOption {
      type = types.str;
      example = "ens18";
      description = "The interface that has the address.";
    };
    address = mkOption {
      type = types.str;
      example = "203.0.113.10";
      description = "The IPv4 address, without a prefix.";
    };
    gateway = mkOption {
      type = types.str;
      example = "198.51.100.1";
      description = "The default gateway, reached directly on the interface.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.network.networks."20-${cfg.interface}" = {
      matchConfig.Name = cfg.interface;
      address = [ "${cfg.address}/32" ];
      dns = [
        "1.1.1.1"
        "8.8.8.8"
      ];
      networkConfig.IPv6AcceptRA = false;
      routes = [
        {
          Gateway = cfg.gateway;
          GatewayOnLink = true;
        }
      ];
    };
  };
}
