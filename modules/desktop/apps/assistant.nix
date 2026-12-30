{
  config,
  inputs,
  lib,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (config.services.assistant) chatbot port;
  host = myvars.private.homeTailnetAddress;
  inherit (myvars.servers) cloud;
  proxyPort = 8317;
  model = "gemini-3.1-flash-lite";
in
{
  imports = [ inputs.nur-packages.nixosModules.assistant ];

  # The cheapest Gemini the assistant recognizes among Antigravity's models.
  services.assistant = {
    enable = true;
    relayPort = proxyPort;
    settings = {
      ASSISTANT_HOST = host;
      ASSISTANT_MODEL_ID = model;
      ASSISTANT_REVIEW_MODEL = model;
      ASSISTANT_MEMORY_MODEL = model;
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

  # The assistant's model calls, logged in to Antigravity as the service user.
  services.cliproxyapi = {
    enable = true;
    settings = {
      config-version = 8;
      server = {
        host = "127.0.0.1";
        port = proxyPort;
      };
      # Not a secret: the assistant's default key on a loopback-only port.
      access.api-keys = [ "local" ];
    };
  };

  # For signing in CLIProxyAPI as its service user with `-antigravity-login -no-browser`.
  environment.systemPackages = [ config.services.cliproxyapi.package ];

  # The pinned nur-packages module still starts agy-bridge; CLIProxyAPI replaces it.
  systemd.services.assistant-agy-bridge.wantedBy = lib.mkForce [ ];

  systemd.services.assistant = {
    wants = lib.mkForce [
      "cliproxyapi.service"
      "network-online.target"
    ];
    after = lib.mkForce [
      "cliproxyapi.service"
      "network-online.target"
    ];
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
