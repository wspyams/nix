{ inputs, myvars, ... }:
let
  inherit (myvars.identity) user home;
in
{
  imports = [ inputs.hjem.nixosModules.default ];

  hjem = {
    clobberByDefault = true;

    users.${user} = {
      enable = true;
      inherit user;
      directory = home;
    };
  };
}
