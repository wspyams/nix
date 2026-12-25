{ sloth, ... }:
let
  home = sloth.concat' sloth.homeDir;
in
{
  flatpak.appId = "io.mpv.Mpv";
  app.binPath = "bin/mpv";

  bubblewrap = {
    network = true;
    sockets.pulse = true;

    bind.rw = [
      sloth.xdgVideosDir
      (sloth.mkdir (home "/.cache/mpv"))
      (sloth.mkdir (home "/.local/state/mpv"))
    ];
    bind.ro = [
      (home "/.config/mpv")
      sloth.xdgDocumentsDir
      sloth.xdgDownloadDir
      sloth.xdgMusicDir
      sloth.xdgPicturesDir
      "/mnt"
    ];
  };
}
