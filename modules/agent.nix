{ myvars, ... }:
{
  imports = [ ./server ];

  virtualisation.podman.enable = true;

  users.users.${myvars.identity.user}.linger = true;

  programs.nix-ld.enable = true;
}
