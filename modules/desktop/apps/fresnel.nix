{ myvars, pkgs, ... }:
{
  environment.systemPackages = [
    pkgs.fresnel-wrapped
    pkgs.claude-code
  ];

  environment.sessionVariables.FRESNEL_GATEWAY = myvars.private.fresnelGateway;
  networking.firewall.allowedTCPPorts = [ 7767 ];
}
