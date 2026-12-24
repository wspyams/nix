{ myvars, ... }:
let
  server = myvars.servers.cloud;
  table = 1554;
in
{
  # Local routes instead of addresses on lo: programs can bind to every address in the prefixes.
  systemd.network.networks."40-lo".routes = map (prefix: {
    Destination = prefix;
    Type = "local";
  }) server.routedPrefixes;

  systemd.network.netdevs."30-yams0" = {
    netdevConfig = {
      Name = "yams0";
      Kind = "ipip";
      MTUBytes = "1480";
    };
    tunnelConfig = {
      Local = server.publicAddress;
      Remote = server.tunnelEdge;
      TTL = 64;
      # Not tied to the .network of ens18: on the server that is a file from outside this repo.
      Independent = true;
    };
  };

  systemd.network.networks."30-yams0" = {
    matchConfig.Name = "yams0";
    linkConfig.RequiredForOnline = false;
    networkConfig.IPv4ReversePathFilter = "loose";
    # The kernel needs an address here to pass the reverse-path check.
    addresses = [
      {
        Address = "169.254.254.11/32";
        Scope = "link";
      }
    ];
    routes = [
      {
        Destination = "0.0.0.0/0";
        Scope = "link";
        Table = table;
      }
    ];
    routingPolicyRules = map (prefix: {
      From = prefix;
      Table = table;
      Priority = 5200;
    }) server.routedPrefixes;
  };

  networking.firewall = {
    checkReversePath = "loose";
    extraCommands = ''
      iptables -C nixos-fw -p 4 -s ${server.tunnelEdge} -m comment --comment yams-tunnel -j nixos-fw-accept 2>/dev/null \
        || iptables -I nixos-fw -p 4 -s ${server.tunnelEdge} -m comment --comment yams-tunnel -j nixos-fw-accept
    '';
  };
}
