{ lib, sloth, ... }:
{
  bubblewrap.bind.rw = lib.mkBefore [
    [
      (sloth.mkdir sloth.appDir)
      sloth.homeDir
    ]
  ];
}
