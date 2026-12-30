{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  assistant = "assistant";
  bot = "assistant-discord-bot";
  chain = "assistant-tailnet";
  jumps = map (user: "OUTPUT -m owner --uid-owner ${user} -j ${chain}") [
    assistant
    bot
  ];

  host = myvars.private.homeTailnetAddress;
  inherit (myvars.servers) cloud;
  gateway = builtins.match "http://([0-9.]+):([0-9]+)/?" myvars.private.fresnelGateway;

  allow =
    user: address: port:
    "iptables -w -A ${chain} -m owner --uid-owner ${user} -p tcp -d ${address} --dport ${toString port} -j RETURN";

  # Marks the assistant's connections to this machine, on a bit that Tailscale does not use.
  marked = "-m connmark --mark 0x100/0x100";
  # A listener of anyone else cannot answer them, so they never open. The first rule is for another user who gets the
  # same port numbers right after such an attempt.
  localRules = [
    "OUTPUT -o lo -p tcp --syn ${marked} -m owner ! --uid-owner ${assistant} -j CONNMARK --and-mark 0xfffffeff"
    "OUTPUT -o lo -p tcp --tcp-flags SYN,ACK SYN,ACK ${marked} -m owner ! --uid-owner ${assistant} -j DROP"
  ];

  removeRules = lib.concatMapStrings (jump: ''
    ip46tables -D ${jump} 2>/dev/null || true
  '') (jumps ++ localRules);
in
{
  # To the tailnet every process on this machine is its owner, so these users only reach what they need there.
  networking.firewall = {
    extraCommands = ''
      ${removeRules}
      ip46tables -N ${chain} 2>/dev/null || ip46tables -F ${chain}
      # Answers to whoever connected to the app or the chat hookup.
      ip46tables -A ${chain} -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
      # The owner's Fresnel, on any address.
      ip46tables -A ${chain} -p tcp --dport 7767 -j REJECT
      # The models of its terminals, the readers' proxy, and the chat hookup.
      ${allow assistant (lib.elemAt gateway 0) (lib.elemAt gateway 1)}
      ${allow assistant cloud.tailnetAddress cloud.readerProxyPort}
      ${allow bot host config.services.assistant.chatbot.port}
      # Tailscale MagicDNS is the resolver in /etc/resolv.conf, and its addresses are in the tailnet ranges below.
      iptables -w -A ${chain} -p udp -d 100.100.100.100 --dport 53 -j RETURN
      iptables -w -A ${chain} -p tcp -d 100.100.100.100 --dport 53 -j RETURN
      ip6tables -w -A ${chain} -p udp -d fd7a:115c:a1e0::53 --dport 53 -j RETURN
      ip6tables -w -A ${chain} -p tcp -d fd7a:115c:a1e0::53 --dport 53 -j RETURN
      # This machine's own address goes over lo, and the routes of other machines have addresses of any kind.
      iptables -w -A ${chain} -d 100.64.0.0/10 -j REJECT
      ip6tables -w -A ${chain} -d fd7a:115c:a1e0::/48 -j REJECT
      ip46tables -A ${chain} -o ${config.services.tailscale.interfaceName} -j REJECT
      # On this machine the bot needs nothing else, and the assistant only its model bridge and what it started itself.
      ip46tables -A ${chain} -o lo -m owner --uid-owner ${bot} -j REJECT
      iptables -w -A ${chain} -o lo -p tcp -d 127.0.0.1 --dport ${toString config.services.assistant.relayPort} -j RETURN
      ip46tables -A ${chain} -o lo ! -p tcp -j REJECT
      ip46tables -A ${chain} -o lo -j CONNMARK --or-mark 0x100
      ${lib.concatMapStrings (jump: ''
        ip46tables -I ${jump}
      '') (jumps ++ localRules)}
    '';
    extraStopCommands = ''
      ${removeRules}
      ip46tables -F ${chain} 2>/dev/null || true
      ip46tables -X ${chain} 2>/dev/null || true
    '';
  };

  # tailscaled connects to the tailnet for any local user who asks (`tailscale nc`), as root and past the rules above.
  systemd.services.tailscaled.serviceConfig.ExecStartPre = [
    "${lib.getExe' pkgs.acl "setfacl"} -m u:${assistant}:---,u:${bot}:--- /run/tailscale"
  ];
}
