{ config, lib, ... }:
let
  inherit (config.private) cloud;
in
{
  options.servers.cloud = {
    tailnetAddress = lib.mkOption {
      type = lib.types.str;
      default = cloud.tailnetAddress;
      description = "Address on the tailnet, the only way in.";
    };

    publicAddress = lib.mkOption {
      type = lib.types.str;
      default = cloud.publicAddress;
      description = "Address on the internet, and the local end of the tunnel.";
    };

    publicGateway = lib.mkOption {
      type = lib.types.str;
      default = cloud.publicGateway;
      description = "The provider's gateway for publicAddress, which is not in its prefix. There is no DHCP.";
    };

    tunnelEdge = lib.mkOption {
      type = lib.types.str;
      default = cloud.tunnelEdge;
      description = "Far end of the tunnel that brings routedPrefixes.";
    };

    routedPrefixes = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = cloud.routedPrefixes;
      description = "Prefixes routed to the server through its tunnel.";
    };

    routedAddresses = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = cloud.routedAddresses;
      description = "Every address in routedPrefixes.";
    };

    hostKey = lib.mkOption {
      type = lib.types.str;
      default = cloud.hostKey;
      description = "SSH host public key.";
    };

    loginKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = cloud.loginKeys;
      description = "Public keys that may log in. Losing one must not lock the user out, so keep two.";
    };
  };
}
