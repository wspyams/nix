{
  lib,
  config,
  ...
}: {
  services.openssh.settings.PasswordAuthentication = false;
  users.users.bot = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      "ssh-mldsa44-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJxWzeYQdtpM5g0krvjmAiVzjgfV+JEYWY0kwHRY9OIm firehose-uplink desktop->firehose"
    ];
  };

  systemd.services.assistant-discord-bot = {
    description = "Assistant Discord Bot";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      Type = "simple";
      User = "assistant";
      Group = "assistant";
      StateDirectory = "assistant-discord-bot";
      RuntimeDirectory = "assistant-discord-bot";
      ExecStart = "${config.users.users.assistant.home}/bot/result/bin/bot-worker";
      Restart = "always";
      RestartSec = "5";
    };
  };

  services.chrony.enable = true;
  networking.firewall.allowedTCPPorts = [
    9422
  ];
  services.prometheus.exporters.node = {
    enable = true;
    enabledCollectors = [ "systemd" ];
    port = 9100;
  };
}
