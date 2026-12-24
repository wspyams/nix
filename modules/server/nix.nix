{
  nix.settings = {
    trusted-users = [ "@wheel" ];
    allowed-users = [ "@wheel" ];
  };
  nix.channel.enable = false;
}
