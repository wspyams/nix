{ sloth, ... }:
{
  flatpak.appId = "org.nixpak.imv";
  app.binPath = "bin/imv";

  bubblewrap.bind.ro = [
    sloth.homeDir
    "/mnt"
  ];
}
