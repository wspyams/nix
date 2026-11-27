{ myvars, ... }:
let
  inherit (myvars.identity) user home;
  server = myvars.servers.cloud;
in
{
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  programs.ssh.extraConfig = ''
    Host cloud
      HostName ${server.tailnetAddress}
      User ${user}
      IdentityFile ${home}/.ssh/bot_vps
      IdentitiesOnly yes

    # Only for a new installation, until it is on the tailnet.
    Host cloud-public
      HostName ${server.publicAddress}
      User ${user}
      IdentityFile ${home}/.ssh/bot_vps
      IdentitiesOnly yes
  '';

  programs.ssh.knownHosts.cloud = {
    hostNames = [
      "cloud"
      server.publicAddress
      server.tailnetAddress
    ];
    publicKey = server.hostKey;
  };
}
