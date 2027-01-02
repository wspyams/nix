{
  config,
  lib,
  mylib,
  myvars,
  ...
}:
let
  domain = "derakkuma.yamil.sh";
  host = myvars.private.homeTailnetAddress;
  inherit (config.services.assistant) port;
in
{
  # Connectors only sign in with OAuth if this is https. mkForce: assistant.nix sets the http address.
  services.assistant.settings.ASSISTANT_PUBLIC_URL = lib.mkForce "https://${domain}";

  services.caddy = {
    enable = true;
    # Every local user could change the proxy through the admin API, and reloading needs it.
    enableReload = false;
    globalConfig = ''
      admin off
      auto_https disable_redirects
      servers {
        protocols h1 h2
      }
    '';
    virtualHosts.${domain} = {
      listenAddresses = [ host ];
      useACMEHost = domain;
      # The addresses of finished sign-ins have codes in them.
      logFormat = null;
      extraConfig = ''
        tls {
          protocols tls1.3
          curves x25519mlkem768
        }
        reverse_proxy ${host}:${toString port}
      '';
    };
  };
  networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 443 ];

  # The name leads to a tailnet address, so Let's Encrypt can only check it through DNS.
  security.acme = {
    acceptTerms = true;
    certs.${domain} = {
      dnsProvider = "cloudflare";
      credentialFiles.CF_DNS_API_TOKEN_FILE = config.age.secrets.acme-cloudflare-token.path;
    };
  };

  # Only root can read it. systemd hands it to the service that gets the certificate.
  age.secrets.acme-cloudflare-token.file = mylib.secretFile "acme-cloudflare-token.age";
}
