{
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) home user;
  name = "assistant-keypaste";
  keypaste = pkgs.callPackage ./package.nix { };
  # The assistant is only offered logins directly in this folder of the vault.
  folder = "Assistant";
  hidden.serviceConfig.InaccessiblePaths = [ "-/run/${name}" ];
in
{
  hjem.users.${user}.packages = [ keypaste ];

  # Added in the assistant's app from here and not from a folder that the assistant can write to: it runs live.
  environment.etc."${name}/plugin".source = builtins.path {
    path = ./plugin;
    name = "${name}-plugin";
  };

  systemd.tmpfiles.settings.${name}."/run/${name}".d = {
    user = "root";
    group = "assistant";
    mode = "0750";
  };

  systemd.sockets.${name} = {
    description = "Logins from keypaste for the assistant";
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "/run/${name}/socket";
      SocketUser = "assistant";
      SocketMode = "0600";
    };
  };

  systemd.services = {
    ${name} = {
      description = "Logins from keypaste for the assistant";
      serviceConfig = {
        ExecStart = lib.escapeShellArgs [
          (lib.getExe pkgs.nodejs_24)
          "${./proxy.ts}"
          (lib.getExe keypaste)
          folder
        ];
        # keypaste only answers its own user. No PrivateTmp: its socket is in /tmp.
        User = user;
        UMask = "0077";
        ReadWritePaths = [ "-${home}/.keypaste" ];

        CapabilityBoundingSet = "";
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
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHome = "read-only";
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectSystem = "strict";
        RestrictAddressFamilies = [ "AF_UNIX" ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
        SystemCallErrorNumber = "EPERM";
        SystemCallFilter = [ "@system-service" ];
      };
    };

    # The same user as the assistant, but they have no use for the socket.
    assistant-fresnel = hidden;
    assistant-browser-host = hidden;
  };
}
