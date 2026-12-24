{
  # On lo, because ens18's .network on the server is a file from outside this repo and
  # tailscale0 is unmanaged.
  systemd.network.networks."40-lo".routingPolicyRules = [
    {
      To = "100.64.0.0/10";
      Table = 52;
      Priority = 5264;
    }
    {
      To = "fd7a:115c:a1e0::/48";
      Table = 52;
      Priority = 5264;
    }
    {
      Family = "both";
      Table = "main";
      Priority = 5266;
    }
  ];
}
