{ sloth, ... }:
{
  imports = [
    ./home.nix
    ./portals.nix
    ./tray.nix
  ];

  flatpak.appId = "com.obsproject.Studio";
  app.binPath = "bin/obs";

  portals = [
    "Camera"
    "FileChooser"
    "Inhibit"
    "OpenURI"
    "ScreenCast"
  ];

  bubblewrap = {
    network = true;
    sockets = {
      pipewire = true;
      pulse = true;
    };

    bind.rw = [
      (sloth.mkdir (sloth.concat' sloth.homeDir "/.config/obs-studio"))
      sloth.xdgVideosDir
    ];
    bind.ro = [
      "/sys/class/drm"
      sloth.xdgPicturesDir
    ];

    env = {
      LD_LIBRARY_PATH = "/run/opengl-driver/lib";
      QT_QPA_PLATFORM = "wayland";
    };
  };
}
