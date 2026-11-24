{ mylib, ... }:
{
  nixpkgs.overlays = mylib.overlays;
}
