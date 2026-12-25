{ sloth, ... }:
let
  home = sloth.concat' sloth.homeDir;
in
{
  imports = [ ./games.nix ];

  flatpak.appId = "com.valvesoftware.Steam";
  app.binPath = "bin/steam";

  dbus.policies."com.steampowered.PressureVessel.*" = "own";

  bubblewrap.bind.rw = [
    (sloth.mkdir (home "/.steam"))
    (sloth.mkdir (home "/.config/SLSsteam"))
    (sloth.mkdir (home "/.config/unity3d"))
    (sloth.mkdir (home "/.local/share/Steam"))
  ];
}
