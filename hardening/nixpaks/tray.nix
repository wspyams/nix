{ lib, ... }:
let
  prefixes = [
    "org.freedesktop"
    "org.kde"
  ];
  names = lib.concatMap (
    prefix:
    lib.concatMap (pid: [
      "${prefix}.StatusNotifierItem-${toString pid}-1"
      "${prefix}.StatusNotifierItem-${toString pid}-2"
    ]) (lib.range 2 99)
  ) prefixes;
in
{
  dbus.policies = lib.genAttrs names (_: "own") // {
    "org.kde.StatusNotifierWatcher" = "talk";
  };
}
