{ myvars, ... }:
let
  inherit (myvars.identity) user home;
in
{
  services.syncthing = {
    enable = true;
    inherit user;
    group = "users";
    dataDir = "${home}/.local/share/syncthing";
    configDir = "${home}/.config/syncthing";
    guiAddress = "127.0.0.1:8384";

    openDefaultPorts = true;
  };
}
