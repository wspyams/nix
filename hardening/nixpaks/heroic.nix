{ sloth, ... }:
let
  home = sloth.concat' sloth.homeDir;
in
{
  imports = [ ./games.nix ];

  flatpak.appId = "com.heroicgameslauncher.hgl";
  app.binPath = "bin/heroic";

  bubblewrap.bind.rw = [
    (sloth.mkdir (home "/.config/heroic"))
    (sloth.mkdir (home "/.local/share/umu"))
    (sloth.mkdir (home "/Games/Heroic"))
  ];
}
