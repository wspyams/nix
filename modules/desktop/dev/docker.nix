{
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;
in
{
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
    daemon.settings.log-driver = "local";
  };

  # Not for the greeter's session, where it fails
  systemd.user.services.docker.unitConfig.ConditionUser = lib.mkForce user;

  # The bot's firehose-edge needs this hard limit
  systemd.services."user@".serviceConfig.LimitNOFILE = "1024:1048576";

  # For `sudo docker` only: the `docker` group is root without a password
  virtualisation.docker = {
    enable = true;
    enableOnBoot = false;
  };

  systemd.services.docker-routing = {
    description = "Route Docker bridge subnets outside Tailscale's table";
    before = [ "docker.service" ];
    wantedBy = [ "docker.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${pkgs.iproute2}/bin/ip rule add to 172.16.0.0/12 lookup main priority 5260 2>/dev/null || true
    '';
  };
}
