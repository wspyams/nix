{ lib, sloth, ... }:
let
  home = sloth.concat' sloth.homeDir;
  runtime = sloth.concat' sloth.runtimeDir;
  # Shared with the host, for the socket that games send RPC to
  runtimeDir = runtime "/app/com.discordapp.Discord";
in
{
  imports = [
    ./portals.nix
    ./shared-tmp.nix
    ./tray.nix
  ];

  flatpak = {
    appId = "com.discord.libdiscord";
    # Without this it takes the microphone as denied and stays muted
    info.Context.sockets = "pulseaudio;wayland;";
  };
  app.binPath = "bin/discord-phoenix";

  portals = [
    "FileChooser"
    "GlobalShortcuts"
    "Inhibit"
    "Notification"
    "OpenURI"
    "ScreenCast"
  ];
  dbus.policies."org.freedesktop.Notifications" = "talk";

  # A second launch, a link and the login in the browser reach it on 127.0.0.1
  pasta.enable = lib.mkForce false;

  bubblewrap = {
    network = true;
    sockets.pulse = true;

    bind.rw = [
      (sloth.mkdir (home "/.cache/discord-phoenix"))
      (sloth.mkdir (home "/.local/share/discord-phoenix"))
      (sloth.mkdir (home "/.local/state/discord-phoenix"))
      (sloth.mkdir runtimeDir)
      sloth.xdgDownloadDir
    ];
    bind.ro = [
      "/etc/group"
      "/etc/machine-id"
      "/etc/passwd"
      sloth.xdgPicturesDir
      sloth.xdgVideosDir
    ];

    env = {
      PULSE_SERVER = sloth.concat' "unix:" (runtime "/pulse/native");
      WAYLAND_DISPLAY = lib.mkForce (
        sloth.concat [
          (runtime "/")
          (sloth.envOr "WAYLAND_DISPLAY" "wayland-0")
        ]
      );
      XDG_RUNTIME_DIR = lib.mkForce runtimeDir;
    };
  };
}
