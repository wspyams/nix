{
  config,
  lib,
  mylib,
  pkgs,
  ...
}:
let
  inherit (config.age) secrets;
  inherit (config.services.assistant) chatbot;
  name = "assistant-discord-bot";
in
{
  # It says which messages are the owner's, so the assistant can neither change it nor read its tokens.
  users.users.${name} = {
    isSystemUser = true;
    group = name;
  };
  users.groups.${name} = { };

  # Where the assistant posts follow-ups. Not a port: every local user could reach that.
  systemd.sockets.${name} = {
    description = "Follow-ups from the assistant to its Discord bot";
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "/run/${name}.sock";
      SocketGroup = "assistant";
      SocketMode = "0660";
    };
  };

  systemd.services.${name} = {
    description = "Discord bot of the assistant";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "assistant.service"
    ];
    restartTriggers = [
      secrets.assistant-chatbot-token.file
      secrets.assistant-discord-token.file
    ];
    environment = {
      DISCORD_TOKEN_FILE = "%d/discord-token";
      HOOKUP_URL = "http://${chatbot.host}:${toString chatbot.port}";
      HOOKUP_TOKEN_FILE = "%d/chatbot-token";
    };
    serviceConfig = {
      ExecStart = lib.getExe pkgs.assistant-discord-bot;
      User = name;
      Group = name;
      LoadCredential = [
        "chatbot-token:${chatbot.tokenFile}"
        "discord-token:${secrets.assistant-discord-token.path}"
      ];
      StateDirectory = name;
      StateDirectoryMode = "0700";
      Restart = "always";
      RestartSec = 10;
      UMask = "0077";

      CapabilityBoundingSet = "";
      InaccessiblePaths = [
        "-/run/agenix"
        "-/run/agenix.d"
        "-/etc/agenix"
      ];
      LockPersonality = true;
      NoNewPrivileges = true;
      PrivateDevices = true;
      PrivateTmp = true;
      ProtectClock = true;
      ProtectControlGroups = true;
      ProtectHome = true;
      ProtectHostname = true;
      ProtectKernelLogs = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      ProtectProc = "invisible";
      ProtectSystem = "strict";
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_NETLINK"
        "AF_UNIX"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" ];
    };
  };

  age.secrets.assistant-discord-token.file = mylib.secretFile "assistant-discord-token.age";
}
