{
  config,
  inputs,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;
  inherit (myvars.displays) side;
in
{
  imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

  config = lib.mkIf config.modules.desktop.gaming.enable {
    hjem.users.${user} = {
      packages = [
        (pkgs.writeShellScriptBin "sober" ''
          if [ -n "$NIRI_SOCKET" ]; then
            if pgrep -f "flatpak run.*org\.vinegarhq\.Sober" >/dev/null 2>&1; then
              exec flatpak run --branch=stable --arch=x86_64 --command=sober --file-forwarding org.vinegarhq.Sober -- "$@"
            fi
            niri msg output ${side.output} position set -- 9999 0
            restore() { niri msg output ${side.output} position set -- ${toString side.x} ${toString side.y}; }
            trap restore EXIT INT TERM HUP
            flatpak run --branch=stable --arch=x86_64 --command=sober --file-forwarding org.vinegarhq.Sober -- "$@"
            status=$?
            restore
            trap - EXIT INT TERM HUP
            exit "$status"
          else
            exec flatpak run --branch=stable --arch=x86_64 --command=sober --file-forwarding org.vinegarhq.Sober -- "$@"
          fi
        '')
      ];

      xdg.data.files."applications/org.vinegarhq.Sober.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=Sober
        GenericName=Roblox Player
        Comment=Play, chat & explore on Roblox (cursor locked to main monitor)
        Icon=org.vinegarhq.Sober
        Keywords=roblox;vinegar;game;gaming;social;experience;launcher;
        MimeType=x-scheme-handler/roblox;x-scheme-handler/roblox-player;
        Categories=GNOME;GTK;Game;
        Terminal=false
        PrefersNonDefaultGPU=true
        SingleMainWindow=true
        Exec=sober %u
        Actions=open-settings;
        X-Flatpak=org.vinegarhq.Sober

        [Desktop Action open-settings]
        Name=Settings
        Exec=flatpak run --branch=stable --arch=x86_64 --command=sober org.vinegarhq.Sober config
      '';
    };

    services.flatpak = {
      enable = true;
      update.auto = {
        enable = true;
        onCalendar = "weekly";
      };
      packages = [ "org.vinegarhq.Sober" ];

      overrides.global = {
        Context.sockets = [
          "wayland"
          "!x11"
          "!fallback-x11"
        ];
      };
    };
  };
}
