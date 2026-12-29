{
  config,
  inputs,
  mylib,
  myvars,
  ...
}:
let
  inherit (config.services.assistant) chatbot port;
  host = myvars.private.homeTailnetAddress;
in
{
  imports = [ inputs.nur-packages.nixosModules.assistant ];

  services.assistant = {
    enable = true;
    gateway = myvars.private.fresnelGateway;
    settings = {
      ASSISTANT_HOST = host;
      ASSISTANT_PUBLIC_URL = "http://${host}:${toString port}";
    };
    chatbot = {
      enable = true;
      inherit host;
      clients = [ myvars.servers.cloud.tailnetAddress ];
      tokenFile = config.age.secrets.assistant-chatbot-token.path;
    };
  };

  age.secrets.assistant-chatbot-token.file = mylib.secretFile "bot/assistant-chatbot-token.age";
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
    port
    chatbot.port
  ];
}
