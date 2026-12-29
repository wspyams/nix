{
  lib,
  myvars,
  pkgs,
  ...
}:
let
  name = "assistant-kdbx";
  bot = "assistant-discord-bot";
  # database: the vault, which is followed. keyFile: its key file, or null.
  inherit (myvars.private.keepass) database keyFile;
  dir = "/var/lib/${name}";
  password = "${dir}/password.cred";
  botSocket = "/run/${name}-bot.sock";
  # Only says whether a passkey request waits.
  passkeyDir = "${name}-passkey";

  hardening = {
    InaccessiblePaths = [
      "-/run/agenix"
      "-/run/agenix.d"
      "-/etc/agenix"
    ];
    LimitCORE = 0;
    LockPersonality = true;
    NoNewPrivileges = true;
    PrivateDevices = true;
    PrivateNetwork = true;
    PrivateTmp = true;
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectProc = "invisible";
    ProtectSystem = "strict";
    RestrictAddressFamilies = [ "AF_UNIX" ];
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    SystemCallArchitectures = "native";
    SystemCallErrorNumber = "EPERM";
    SystemCallFilter = [ "@system-service" ];
    UMask = "0077";
  };
  socket = {
    wantedBy = [ "sockets.target" ];
    unitConfig.ConditionPathExists = password;
  };
  hidden.serviceConfig.InaccessiblePaths = [ "-/run/${name}" ];
in
{
  # Not the assistant's user: its shell could read the vault.
  users.users.${name} = {
    isSystemUser = true;
    group = name;
  };
  users.groups.${name} = { };

  # Added in the assistant's app from here and not from a folder that the assistant can write to: it runs live.
  environment.etc."${name}/plugin".source = builtins.path {
    path = ./plugin;
    name = "${name}-plugin";
  };

  # The bot shows the requests, and only it can tell the reader that the owner allowed one.
  services.assistant.chatbot.secretAccess = true;
  # The browser's sign-ins with a passkey, which the reader signs.
  services.assistant.settings.ASSISTANT_PASSKEY_SOCKET = "/run/${name}/socket";

  systemd = {
    tmpfiles.settings.${name} = {
      ${dir}.d = {
        user = "root";
        group = name;
        mode = "0750";
      };
      "/run/${name}".d = {
        user = "root";
        group = "assistant";
        mode = "0750";
      };
    };

    sockets.${name} = lib.recursiveUpdate socket {
      description = "Logins from the vault for the assistant";
      socketConfig = {
        ListenStream = "/run/${name}/socket";
        FileDescriptorName = "assistant";
        SocketUser = "assistant";
        SocketMode = "0600";
      };
    };
    sockets."${name}-bot" = lib.recursiveUpdate socket {
      description = "The owner's answers to requests for a login";
      socketConfig = {
        ListenStream = botSocket;
        FileDescriptorName = "bot";
        Service = "${name}.service";
        SocketUser = bot;
        SocketMode = "0600";
      };
    };

    # KeePassXC replaces the file when it saves, which this notices too.
    paths."${name}-copy" = {
      description = "Changes of the vault";
      wantedBy = [ "multi-user.target" ];
      pathConfig.PathChanged = [ database ] ++ lib.optional (keyFile != null) keyFile;
    };

    services = {
      ${name} = {
        description = "Logins from the vault for the assistant";
        serviceConfig = hardening // {
          ExecStart = lib.escapeShellArgs [
            (lib.getExe pkgs.nodejs_24)
            "${./reader.ts}"
            (lib.getExe' pkgs.keepassxc "keepassxc-cli")
            dir
          ];
          Sockets = [
            "${name}.socket"
            "${name}-bot.socket"
          ];
          LoadCredentialEncrypted = "vault-password:${password}";
          RuntimeDirectory = passkeyDir;
          User = name;
          Group = name;
          CapabilityBoundingSet = "";
          ProtectHome = true;
        };
      };

      # The reader has no access to the home, and nothing of the assistant's runs here.
      "${name}-copy" = {
        description = "Copy of the vault for the assistant's reader";
        wantedBy = [ "multi-user.target" ];
        # Several saves in a row are normal, and a limit would end the watch.
        startLimitIntervalSec = 0;
        script = ''
          copy() {
            # Again if it was saved meanwhile.
            until cmp -s -- "$1" "$2"; do
              install -o root -g ${name} -m 0440 -- "$1" "$2.new"
              mv -f -- "$2.new" "$2"
            done
          }
          copy ${lib.escapeShellArg database} ${dir}/vault.kdbx
          ${
            if keyFile == null then
              "rm -f ${dir}/vault.keyx"
            else
              "copy ${lib.escapeShellArg keyFile} ${dir}/vault.keyx"
          }
        '';
        path = [ pkgs.diffutils ];
        serviceConfig = hardening // {
          Type = "oneshot";
          CapabilityBoundingSet = [
            "CAP_CHOWN"
            "CAP_DAC_READ_SEARCH"
          ];
          ProtectHome = "read-only";
          ReadWritePaths = [ dir ];
        };
      };

      ${bot}.environment = {
        KDBX_SOCKET = botSocket;
        KDBX_PASSKEYS_WAITING = "/run/${passkeyDir}/waiting";
      };

      # The same user as the assistant, but they have no use for the socket.
      assistant-fresnel = hidden;
      assistant-browser-host = hidden;
    };
  };
}
