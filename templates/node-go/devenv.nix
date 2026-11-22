{ pkgs, ... }:

{
  languages.go.enable = true;

  packages = [
    pkgs.nodejs_26
    pkgs.pnpm
    pkgs.docker-client
    pkgs.docker-compose
    pkgs.gnumake
    pkgs.git
  ];
}
