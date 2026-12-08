{ myvars, pkgs, ... }:
let
  inherit (myvars.identity) user;
  inherit (myvars.displays) main;
in
{
  hjem.users.${user}.packages = [
    pkgs.woomer
    (pkgs.writeShellApplication {
      name = "woomer-toggle";
      runtimeInputs = [
        pkgs.procps
        pkgs.woomer
      ];
      text = ''
        pkill -x woomer || exec woomer --monitor ${main.output}
      '';
    })
  ];
}
