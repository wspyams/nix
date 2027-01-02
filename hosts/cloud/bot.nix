{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  server = myvars.servers.cloud;
  inherit (myvars.private.cloud) notice;
  inherit (config.services.botStack) apiDomain;
  logsDomain = "logs.yamil.sh";
  pqTls = lib.mkAfter ''
    tls {
      protocols tls1.3
      curves x25519mlkem768
    }
  '';
in
{
  # chat_minute is partitioned by day in the server's time zone.
  services.clickhouse.serverConfig.timezone = "UTC";
  systemd.services.clickhouse.serviceConfig.CPUWeight = 25;
  environment.systemPackages = [ pkgs.python3 ];

  services.botStack = {
    stream = {
      enable = true;
      workers = 3;
      relay = true;
      settings = {
        noticeIps = notice.ips;
        noticeText = notice.text;
      };
      environment.BOT_EDGE_PUBLIC_URL = "https://${apiDomain}";
      upstreams = map (p: "http://127.0.0.1:${toString p}") (lib.range 9500 9507);
      uplink.ports = [
        19404
        19405
        18123
        17790
        18025
      ];
      uplink.openPorts = [
        9412
        9421
        9422
      ];
      uplink.authorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJxWzeYQdtpM5g0krvjmAiVzjgfV+JEYWY0kwHRY9OIm firehose-uplink desktop->firehose"
      ];
    };

    firehoseShards = {
      count = 4;
      sourceIps = server.routedAddresses;
      settings.globalJoinsPerSecond = 90;
    };

    backfill = {
      enable = true;
      moderatorLists.enable = true;
      settings = {
        url = "https://logs.cyex.app";
        source = "cyex";
        sourceIp = lib.last server.routedAddresses;
        # Name history comes from the imported twitch-history table.
        rps = 0;
        tagsRps = 1;
        peers = [
          "spanix=https://logs.spanix.team"
          "susgee=https://logs.susgee.dev"
        ];
        peerRps = 0;
        logsSources = [ ];
        logsRps = 0.5;
        logsMinFreeGb = 400;
        cosmeticsBttvRps = 0.5;
        cosmeticsFfzRps = 0.5;
        cosmetics7tvRps = 0.5;
        cosmetics7tvUsersRps = 0.2;
        cosmetics7tvDailyMax = 61000;
        cosmetics7tvEventChannels = 0;
      };
    };

    firehosePeers.enable = true;

    queryAssistant = {
      url = "http://${myvars.private.homeTailnetAddress}:8788";
      posts = true;
    };

    ownerStyle.twitch.enable = true;
    ownerStyle.sevenTv.enable = true;

    logs = {
      enable = true;
      domain = logsDomain;
      optOut.enable = true;
      settings = {
        contactUserId = "895191735";
        maxPerClient = 6;
      };
    };

    apiDomain = "api.yamil.sh";
    feed.enable = false;
  };

  services.caddy.virtualHosts = {
    "firehose.yamil.sh".extraConfig = ''
      respond "firehose.yamil.sh is retired. Connect to wss://${apiDomain}/firehose?jsonBasic=true" 410
      tls {
        protocols tls1.3
        curves x25519mlkem768
      }
    '';
    ${apiDomain}.extraConfig = pqTls;
    ${logsDomain}.extraConfig = pqTls;
  };
  # Only set by the bot's module for a stream with a domain of its own.
  systemd.services.caddy.serviceConfig.LimitNOFILE = 1048576;

  systemd.services.bot-gateway-discord.restartIfChanged = false;
  systemd.services.bot-gateway-twitch.restartIfChanged = false;
  services.bot.gatewayDiscord = {
    enable = true;
    settings.discordApplicationId = "1470809491468714075";
  };
  services.bot.gatewayTwitch = {
    enable = true;
    settings = {
      twitchBotUserId = "1541237153";
      twitchAuthorizePublicUrl = "https://api.yamil.sh";
      twitchSendTransport = "helix";
    };
  };
  services.bot.worker = {
    enable = true;
    settings = {
      ownersDiscord = [ "398304429788626946" ];
      ownersTwitch = [ "895191735" ];
      discordApplicationId = "1470809491468714075";
      defaultPrefix = "-";
      devEvalEnabled = true;
      queryFresnelUrl = myvars.private.fresnelGateway;
      queryWakeWord = "derakkuma";
    };
  };
  services.bot.firehose.enable = lib.mkForce false;
}
