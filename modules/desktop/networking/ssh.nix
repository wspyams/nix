{ lib, myvars, ... }:
let
  inherit (myvars.identity) user home;
  server = myvars.servers.cloud;
  kexAlgorithms = [
    "mlkem768x25519-sha256"
    "mlkem768nistp256-sha256"
    "sntrup761x25519-sha512"
    "sntrup761x25519-sha512@openssh.com"
  ];
in
{
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      KexAlgorithms = kexAlgorithms;
    };
  };

  programs.ssh.extraConfig = ''
    Host cloud
      HostName ${server.tailnetAddress}
      User ${user}
      IdentityFile ${home}/.ssh/id_mldsa44_ed25519
      IdentitiesOnly yes
      KexAlgorithms ${lib.concatStringsSep "," kexAlgorithms}

    # Only for a new installation, until it is on the tailnet.
    Host cloud-public
      HostName ${server.publicAddress}
      User ${user}
      IdentityFile ${home}/.ssh/id_mldsa44_ed25519
      IdentitiesOnly yes
      KexAlgorithms ${lib.concatStringsSep "," kexAlgorithms}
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
