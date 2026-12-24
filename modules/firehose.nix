{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [ inputs.bot.nixosModules.default ];

  services.botStack.enable = true;
  systemd.tmpfiles.rules = lib.optional (
    config.services.botStack.secretsDir == "/var/lib/bot-secrets"
  ) "d /var/lib/bot-secrets 0700 root root -";
  services.journald.settings.Journal.SystemMaxUse = "2G";
  environment.systemPackages = [
    (import (inputs.bot + "/nix/packages.nix") { inherit pkgs; }).nisshi
    pkgs.natscli
    pkgs.rsync
  ];
}
