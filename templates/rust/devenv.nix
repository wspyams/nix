{ pkgs, ... }:

{
  languages.rust.enable = true;

  packages = [
    pkgs.cmake
    pkgs.pkg-config
  ];
}
