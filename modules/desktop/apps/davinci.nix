{ myvars, pkgs, ... }:
let
  inherit (myvars.identity) user;
in
{
  hjem.users.${user}.packages = [ pkgs.davinci-resolve ];
}
