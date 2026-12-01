{ config, lib, ... }:
let
  inherit (config.virtualisation) docker;

  publishOnLoopback = {
    ip = "127.0.0.1";
    default-network-opts.bridge."com.docker.network.bridge.host_binding_ipv4" = "127.0.0.1";
  };
in
{
  config.virtualisation.docker = {
    daemon.settings = lib.mkIf docker.enable publishOnLoopback;
    rootless.daemon.settings = lib.mkIf docker.rootless.enable publishOnLoopback;
  };
}
