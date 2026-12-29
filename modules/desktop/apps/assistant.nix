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
      clients = [ cloud.tailnetAddress ];
      tokenFile = config.age.secrets.assistant-chatbot-token.path;
    };
  };

  # The daemon knows its owner by the tailnet login, and refuses loopback.
  systemd.services.assistant = {
    path = [ pkgs.fresnel-wrapped ];
    environment = {
      FRESNEL_DAEMON = host;
      # Not HTTPS_PROXY: the proxy only lets the readers' sites through, and the backend needs others.
      READER_PROXY = "http://${cloud.tailnetAddress}:${toString cloud.readerProxyPort}";
    };
  };

  age.secrets.assistant-chatbot-token.file = mylib.secretFile "bot/assistant-chatbot-token.age";
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
    port
    chatbot.port
  ];
}
