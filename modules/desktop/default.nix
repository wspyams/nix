{ mylib, ... }:
{
  imports = mylib.scanPaths ./. ++ [ ../../hardening ];
}
