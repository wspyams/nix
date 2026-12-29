{ pkgs, ... }:
{
  # What connectors start with: npx and uvx. No python3 here: uv would take it over its own, and a Python from nixpkgs
  # does not find the libraries that some wheels need. The one uv downloads runs through nix-ld, which has them.
  systemd.services.assistant.path = [
    pkgs.nodejs_24
    pkgs.uv
  ];
}
