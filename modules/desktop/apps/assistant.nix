{
  config,
  inputs,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (config.services.assistant) chatbot port;
  host = myvars.private.homeTailnetAddress;
  inherit (myvars.servers) cloud;
in
{
  imports = [ inputs.nur-packages.nixosModules.assistant ];

  services.assistant = {
    enable = true;
    gateway = myvars.private.fresnelGateway;
    settings = {
      ASSISTANT_HOST = host;
      ASSISTANT_MODEL_ID = "claude-sonnet-5-6";
      ASSISTANT_PUBLIC_URL = "http://${host}:${toString port}";
    };
    browser.enable = true;
    chatbot = {
      enable = true;
      inherit host;
      clients = [
        cloud.tailnetAddress
        host
      ];
      tokenFile = config.age.secrets.assistant-chatbot-token.path;
    };
  };

  systemd.services.assistant = {
    restartTriggers = [ config.age.secrets.assistant-chatbot-token.file ];
    path = [ pkgs.fresnel-wrapped ];
    environment = {
      # Not HTTPS_PROXY: the proxy only lets the readers' sites through, and the backend needs others.
      READER_PROXY = "http://${cloud.tailnetAddress}:${toString cloud.readerProxyPort}";
    };
  };

  # The app listens on the tailnet address only. This is http://localhost and http://home on this machine, and nothing
  # another machine can reach.
  systemd.sockets.assistant-local = {
    description = "The assistant's app on this machine's own names";
    wantedBy = [ "sockets.target" ];
    listenStreams = map (address: "${address}:${toString port}") [
      "127.0.0.1"
      "127.0.0.2"
      "[::1]"
    ];
  };
  systemd.services.assistant-local = {
    description = "The assistant's app on this machine's own names";
    serviceConfig = {
      ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd ${host}:${toString port}";
      CapabilityBoundingSet = "";
      DynamicUser = true;
      PrivateDevices = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
      ];
    };
  };

  systemd.services.assistant-chatbot-token-hash.restartTriggers = [
    config.age.secrets.assistant-chatbot-token.file
  ];

  age.secrets.assistant-chatbot-token.file = mylib.secretFile "bot/assistant-chatbot-token.age";
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
    port
    chatbot.port
  ];
}
