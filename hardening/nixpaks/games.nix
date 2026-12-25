{ sloth, ... }:
let
  runtime = sloth.concat' sloth.runtimeDir;
in
{
  imports = [
    ./hidraw.nix
    ./home.nix
    ./portals.nix
    ./shared-tmp.nix
    ./tray.nix
  ];

  hidrawDir = "/dev/gamepad-hidraw";

  portals = [ "OpenURI" ];
  dbus.policies."com.feralinteractive.GameMode" = "talk";

  bubblewrap = {
    network = true;
    sockets = {
      pulse = true;
      x11 = true;
    };

    bind.rw = [
      (sloth.mkdir (runtime "/app/com.discordapp.Discord"))
      [
        (sloth.concat [
          (runtime "/nixpak-bus-")
          sloth.instanceId
        ])
        (runtime "/bus")
      ]
    ];
    bind.ro = [
      "/etc/group"
      "/etc/machine-id"
      "/etc/passwd"
      "/run/current-system"
      "/run/opengl-driver-32"
      "/sys/dev"
    ];
    bind.dev = [
      [
        "/dev/gamepad-input"
        "/dev/input"
      ]
    ];

    env.DISPLAY = sloth.envOr "DISPLAY" ":0";
  };
}
