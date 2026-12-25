{ lib, sloth, ... }:
let
  home = sloth.concat' sloth.homeDir;
in
{
  imports = [
    ./hidraw.nix
    ./portals.nix
    ./shared-tmp.nix
  ];

  flatpak.appId = "net.imput.helium";
  app.binPath = "bin/helium";
  hidrawDir = "/dev/fido-hidraw";

  portals = [
    "Camera"
    "FileChooser"
    "Inhibit"
    "OpenURI"
    "Print"
    "ScreenCast"
    "Secret"
  ];
  dbus.policies = {
    "org.freedesktop.Notifications" = "talk";
    "org.mpris.MediaPlayer2.chromium.*" = "own";
    "org.mpris.MediaPlayer2.helium.*" = "own";
  };

  # Local web interfaces and development servers.
  pasta.enable = lib.mkForce false;

  bubblewrap = {
    network = true;
    sockets.pulse = true;

    bind.rw = [
      (sloth.mkdir (home "/.config/net.imput.helium"))
      (sloth.mkdir (home "/.cache/net.imput.helium"))
      (sloth.mkdir (sloth.concat' sloth.runtimeDir "/app/org.keepassxc.KeePassXC"))
      sloth.xdgDownloadDir
    ];
    bind.ro = [
      "/etc/chromium"
      "/etc/helium"
      "/etc/machine-id"
      "/etc/passwd"
      "/etc/static"
      (home "/.pki/nssdb")
      sloth.xdgDocumentsDir
      sloth.xdgPicturesDir
      sloth.xdgVideosDir
    ];
  };
}
