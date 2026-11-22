{ inputs }:
{
  chatterino7 = import ./chatterino7.nix;
  claude-code = import ./claude-code.nix;
  nur-packages = inputs.nur-packages.overlays.default;
}
