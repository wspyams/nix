{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  server = myvars.servers.cloud;
  client = myvars.private.homeTailnetAddress;
  port = server.readerProxyPort;
  tailnet = config.services.tailscale.interfaceName;

  domains = [
    "x.com"
    "twitter.com"
    "twimg.com"
    "4chan.org"
    "4cdn.org"
  ];
in
{
  services.tinyproxy = {
    enable = true;
    settings = {
      Listen = server.tailnetAddress;
      Port = port;
      Allow = client;
      # Without this address a connection fails, it does not fall back to the server's own.
      Bind = lib.head server.routedAddresses;
      ConnectPort = 443;
      Filter = pkgs.writeText "reader-proxy-domains" (
        lib.concatMapStrings (domain: "(^|\\.)${lib.escapeRegex domain}$\n") domains
      );
      FilterType = "ere";
      FilterDefaultDeny = true;
      DisableViaHeader = true;
      MaxClients = 20;
      LogLevel = "Warning";
    };
  };

  systemd.services.tinyproxy = {
    # The address to listen on appears only once tailscaled is connected.
    after = [ "tailscaled.service" ];
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig = {
      RestartSec = 5;
      CapabilityBoundingSet = "";
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      MemoryMax = "128M";
      NoNewPrivileges = true;
      PrivateDevices = true;
      PrivateTmp = true;
      ProtectControlGroups = true;
      ProtectHome = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      ProtectSystem = "strict";
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
        "AF_INET6"
      ];
      RestrictNamespaces = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" ];
    };
  };

  networking.firewall = {
    # In mangle, so that it is decided before every filter chain, Tailscale's included.
    extraCommands = ''
      iptables -w -t mangle -N reader-proxy 2>/dev/null || true
      iptables -w -t mangle -F reader-proxy
      iptables -w -t mangle -A reader-proxy -i ${tailnet} -s ${client} -j RETURN
      iptables -w -t mangle -A reader-proxy -j DROP
      iptables -w -t mangle -I PREROUTING -d ${server.tailnetAddress} -p tcp --dport ${toString port} -j reader-proxy
      iptables -w -A nixos-fw -i ${tailnet} -s ${client} -d ${server.tailnetAddress} -p tcp --dport ${toString port} -j nixos-fw-accept
    '';
    extraStopCommands = ''
      iptables -w -t mangle -D PREROUTING -d ${server.tailnetAddress} -p tcp --dport ${toString port} -j reader-proxy 2>/dev/null || true
      iptables -w -t mangle -F reader-proxy 2>/dev/null || true
      iptables -w -t mangle -X reader-proxy 2>/dev/null || true
    '';
  };
}
