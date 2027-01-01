{
  config,
  lib,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  user = "assistant";
  name = "assistant-fresnel";
  home = "/var/lib/${name}";
  patches = "/var/lib/assistant-patches";
  socket = "/run/${name}/daemon.sock";
  # Only from this machine: the firewall keeps it closed.
  port = 7768;

  gitconfig = pkgs.writeText "${name}-gitconfig" ''
    [user]
        name = assistant
        email = assistant@localhost
    [init]
        defaultBranch = main
    # The empty helper drops the one in /etc/gitconfig, whose token only ${myvars.identity.user} can read.
    [credential "https://github.com"]
        helper =
        helper = "!printf \"username=x-access-token\\npassword=$(cat /run/credentials/${name}.service/github-token)\\n\""
  '';

  # The daemon asks `tailscale whois` who connects, and the assistant has no access to Tailscale. The port can only be
  # reached from this machine, which Tailscale would call the owner too.
  whois = pkgs.writeShellScript "${name}-whois" ''
    [[ $1 == whois && $3 == ${lib.escapeShellArg myvars.private.homeTailnetAddress}:* ]] || exit 1
    echo ${
      lib.escapeShellArg (builtins.toJSON { UserProfile.LoginName = myvars.private.tailnetLogin; })
    }
  '';
in
{
  # Terminals start the user's login shell. There is no password and no key to log in with.
  users.users.${user}.shell = pkgs.bashInteractive;

  systemd.tmpfiles.settings.${name} = {
    ${home}.d = {
      inherit user;
      group = user;
      mode = "0700";
    };
    "${home}/.claude".d = {
      inherit user;
      group = user;
      mode = "0700";
    };
    "${home}/.claude/CLAUDE.md"."L+".argument = "${../../../agents/global-rules.md}";
    "${home}/.claude/skills"."L+".argument = "${../../../agents/skills}";
    # What the assistant hands over for review.
    ${patches}.d = {
      inherit user;
      group = user;
      mode = "0755";
    };
  };

  systemd.services.assistant.environment.FRESNEL_DAEMON = socket;

  systemd.services.${name} = {
    description = "Terminals of the assistant";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    # A restart closes every terminal, so an update waits for one by hand or for the next boot.
    restartIfChanged = false;
    path = [ "/run/current-system/sw" ];
    environment = {
      FRESNEL_GATEWAY = myvars.private.fresnelGateway;
      GIT_CONFIG_GLOBAL = gitconfig;
      HOME = home;
      XDG_RUNTIME_DIR = "/run/${name}";
    }
    // lib.optionalAttrs (myvars.private ? tailnetLogin) { SLOP_TAILSCALE_BIN = whois; };
    serviceConfig = {
      ExecStart = lib.escapeShellArgs (
        [
          (lib.getExe' pkgs.fresnel-wrapped "fresnel-daemon")
          "--foreground"
          "--socket"
          socket
        ]
        # The owner can add this machine at the port as a remote and watch.
        ++ lib.optionals (myvars.private ? tailnetLogin) [
          "--listen"
          (toString port)
          "--allow"
          myvars.private.tailnetLogin
        ]
      );
      User = user;
      Group = user;
      WorkingDirectory = home;
      RuntimeDirectory = name;
      RuntimeDirectoryMode = "0700";
      LoadCredential = "github-token:${config.age.secrets.assistant-gh-token.path}";
      Restart = "always";
      RestartSec = 10;
      # Its patches are for others to read; its home is closed.
      UMask = "0022";

      # Commands here are not reviewed like the backend's own, and they run as the same user: without its files and its
      # processes in sight, they cannot change the assistant's rules.
      InaccessiblePaths = [
        "/var/lib/assistant"
        "-/etc/agenix"
        "-/run/agenix"
        "-/run/agenix.d"
        "-/run/assistant-discord-bot.sock"
      ];
      PrivatePIDs = true;
      ReadWritePaths = [
        home
        patches
      ];

      CapabilityBoundingSet = "";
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
      SystemCallErrorNumber = "EPERM";
      SystemCallFilter = [ "@system-service" ];
    };
  };

  age.secrets.assistant-gh-token.file = mylib.secretFile "assistant-gh-token.age";
}
