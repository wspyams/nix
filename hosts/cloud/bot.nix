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
  inherit (config.services.botStack) apiDomain stream;
  edge = lib.genList (n: "127.0.0.1:${toString (stream.port + n)}") stream.workers;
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
        rps = 3;
        tagsRps = 1;
        peers = [
          "spanix=https://logs.spanix.team"
          "susgee=https://logs.susgee.dev"
        ];
        peerRps = 1;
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

    ownerStyle.twitch.enable = true;
    ownerStyle.sevenTv.enable = true;

    logs = {
      enable = true;
      domain = "logs.yamil.sh";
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
    ${apiDomain}.extraConfig = ''
      handle /v1/chat {
        encode zstd gzip
        reverse_proxy ${toString edge} {
          lb_policy least_conn
          lb_try_duration 10s
          health_uri /healthz
          health_interval 5s
          fail_duration 10s
          flush_interval -1
        }
      }
    '';
    "firehose.yamil.sh".extraConfig = ''
      header Access-Control-Allow-Origin *
      @websocket {
        header Connection *Upgrade*
        header Upgrade websocket
      }
      handle @websocket {
        respond "firehose.yamil.sh is retired. Connect to wss://${apiDomain}/firehose?jsonBasic=true" 410
      }
      handle /v1/chat {
        redir https://${apiDomain}{uri} 308
      }
      handle {
        respond "firehose.yamil.sh is retired. The stream is at wss://${apiDomain}/firehose?jsonBasic=true and https://${apiDomain}/v1/chat" 410
      }
    '';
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
    };
  };
  services.bot.firehose.enable = lib.mkForce false;
}
