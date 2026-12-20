{ myvars, pkgs, ... }:
{
  hjem.users.${myvars.identity.user}.packages = [ pkgs.opencode ];
}
