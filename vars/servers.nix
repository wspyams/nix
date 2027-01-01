{ config, lib, ... }:
let
  inherit (config.private) cloud;
in
{
  options.servers.cloud = {
    tailnetAddress = lib.mkOption {
      type = lib.types.str;
      default = cloud.tailnetAddress;
      description = "Address on the tailnet";
    };

    publicAddress = lib.mkOption {
      type = lib.types.str;
      default = cloud.publicAddress;
      description = "Address on the internet, and the local end of the tunnel";
    };

    publicGateway = lib.mkOption {
      type = lib.types.str;
      default = cloud.publicGateway;
      description = "The provider's gateway for publicAddress";
    };

    tunnelEdge = lib.mkOption {
      type = lib.types.str;
      default = cloud.tunnelEdge;
      description = "Far end of the tunnel that brings routedPrefixes";
    };

    routedPrefixes = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = cloud.routedPrefixes;
      description = "Prefixes routed to the server through its tunnel";
    };

    routedAddresses = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = cloud.routedAddresses;
      description = "Every address in routedPrefixes";
    };

    readerProxyPort = lib.mkOption {
      type = lib.types.port;
      default = 8118;
      description = "Port on tailnetAddress of the proxy that the assistant's readers use";
    };

    hostKey = lib.mkOption {
      type = lib.types.str;
      default = cloud.hostKey;
      description = "SSH host public key";
    };

    loginKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = cloud.loginKeys;
      description = "Public keys that are allowed to login";
    };
  };
}
