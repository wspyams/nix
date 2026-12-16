{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    gcc
    clang
    gnumake
    cmake
    ninja
    pkg-config
    gdb
    clang-tools
  ];
}
