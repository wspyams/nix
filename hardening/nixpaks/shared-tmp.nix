{ config, sloth, ... }:
{
  bubblewrap.bind.rw = [
    [
      (sloth.mkdir (sloth.concat' sloth.runtimeDir "/nixpak-${config.flatpak.appId}-tmp"))
      "/tmp"
    ]
  ];
}
