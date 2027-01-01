{ myvars, ... }:
let
  server = myvars.servers.cloud;
in
{
  imports = [
    ./routed-block.nix
    ./reader-proxy.nix
    ./tailnet-split.nix
    ./rps.nix
    ./static-address.nix
  ];

  networking.useNetworkd = true;
  networking.staticAddress = {
    enable = true;
    interface = "ens18";
    address = server.publicAddress;
    gateway = server.publicGateway;
  };
  networking.firewall = {
    enable = true;
    logRefusedConnections = false;
    interfaces.tailscale0.allowedTCPPorts = [ 22 ];
  };

  services.tailscale = {
    enable = true;
    openFirewall = false;
  };
  networking.rps = {
    enable = true;
    interface = "ens18";
    unit = "bot-ens18-rps";
  };
  networking.interfaces.lo.mtu = 1280;
  systemd.network.config.networkConfig = {
    ManageForeignRoutingPolicyRules = false;
    ManageForeignRoutes = false;
  };
}
