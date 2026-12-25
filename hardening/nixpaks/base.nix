{
  config,
  lib,
  sloth,
  ...
}:
let
  cfg = config.bubblewrap;
in
{
  gpu.enable = true;
  dbus.enable = lib.mkDefault false;
  etc.sslCertificates.enable = cfg.network;

  # Its own loopback: services on 127.0.0.1 are out of reach.
  pasta = {
    enable = cfg.network;
    args = [ "--quiet" ];
  };

  bubblewrap = {
    network = lib.mkDefault false;
    clearEnv = true;
    newSession = true;
    dieWithParent = true;
    sockets.wayland = true;

    bind.ro = [
      [
        "/etc/static/fonts"
        "/etc/fonts"
      ]
      "/etc/egl"
      "/etc/localtime"
      "/etc/zoneinfo"
    ];

    bind.dev = [
      "/dev/nvidia0"
      "/dev/nvidiactl"
      "/dev/nvidia-modeset"
      "/dev/nvidia-uvm"
    ];

    tmpfs = [ "/dev/shm" ];

    env = {
      HOME = sloth.homeDir;
      USER = sloth.env "USER";
      XDG_RUNTIME_DIR = sloth.runtimeDir;
      XDG_SESSION_TYPE = "wayland";
      WAYLAND_DISPLAY = sloth.envOr "WAYLAND_DISPLAY" "wayland-0";
      LANG = sloth.envOr "LANG" "C.UTF-8";
      LOCALE_ARCHIVE = sloth.envOr "LOCALE_ARCHIVE" "/run/current-system/sw/lib/locale/locale-archive";
      LIBVA_DRIVER_NAME = sloth.envOr "LIBVA_DRIVER_NAME" "nvidia";
      NVD_BACKEND = sloth.envOr "NVD_BACKEND" "direct";
    };
  };
}
