{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    rustup
    gcc
    pkg-config
  ];
}
