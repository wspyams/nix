{ config, lib, ... }:
let
  cfg = config.hardening;
  ports = lib.concatMapStringsSep "," toString (lib.unique cfg.internetBlockedPorts);
  sshPorts = config.services.openssh.ports;
  sunshinePorts = lib.optionals config.services.sunshine.enable (
    map (offset: config.services.sunshine.settings.port + offset) [
      (-5)
      0
      1
      9
      10
      11
      13
      21
    ]
  );
in
{
  options.hardening = {
    internetBlockedPorts = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = sshPorts ++ [ 7767 ] ++ sunshinePorts;
      defaultText = lib.literalMD "the ports of sshd, Fresnel and, if enabled, Sunshine";
      description = ''
        Ports, TCP and UDP, that refuse new connections from public addresses. Private and
        link-local sources and the tailnet are not affected. The defaults are SSH, for which no
        key is authorized, and Fresnel and Sunshine, which are meant for the tailnet.
      '';
    };

    ssh.tailnetOnly = lib.mkEnableOption "accepting SSH over the tailnet only, not from the LAN";
  };

  config = lib.mkMerge [
    {
      boot.kernel.sysctl = {
        "net.ipv4.conf.*.accept_redirects" = 0;
        "net.ipv6.conf.*.accept_redirects" = 0;
        "net.ipv4.conf.*.send_redirects" = 0;
      };

      services.openssh.authorizedKeysInHomedir = false;
    }

    (lib.mkIf (config.networking.firewall.backend == "iptables") {
      networking.firewall.extraCommands = "ip46tables -P FORWARD DROP";
    })

    (lib.mkIf (cfg.internetBlockedPorts != [ ]) {
      networking.firewall.extraCommands = ''
        ip46tables -N hardening-internet 2>/dev/null || ip46tables -F hardening-internet
        ip46tables -A hardening-internet -i ${config.services.tailscale.interfaceName} -j RETURN
        for source in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 169.254.0.0/16; do
          iptables -w -A hardening-internet -s "$source" -j RETURN
        done
        for source in fc00::/7 fe80::/10; do
          ip6tables -w -A hardening-internet -s "$source" -j RETURN
        done
        ip46tables -A hardening-internet -j DROP
        for protocol in tcp udp; do
          ip46tables -I nixos-fw ! -i lo -p "$protocol" -m multiport --dports ${ports} \
            -m conntrack --ctstate NEW -j hardening-internet
        done
      '';
    })

    (lib.mkIf cfg.ssh.tailnetOnly {
      services.openssh.openFirewall = lib.mkForce false;
      networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts =
        sshPorts;
    })
  ];
}
