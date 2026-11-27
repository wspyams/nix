{ myvars, ... }:
{
  services.tailscale = {
    enable = true;

    extraUpFlags = [
      "--login-server=${myvars.private.headscale}"
      "--accept-routes"
      "--accept-dns=true"
    ];

    openFirewall = false;
  };

  boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = 1;
}
