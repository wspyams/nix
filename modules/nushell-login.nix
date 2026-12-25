{ myvars, pkgs, ... }:
{
  programs.nushell.enable = true;
  environment.shells = [ pkgs.nushell ];
  users.users.${myvars.identity.user}.shell = pkgs.nushell;
}
