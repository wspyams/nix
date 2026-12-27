{
  config,
  inputs,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (pkgs) coreutils;
  discordDir = "app/com.discordapp.Discord";
in
{
  nixpkgs.overlays = [
    (final: prev: {
      nixpaks =
        let
          mkNixPak = import "${inputs.nixpak}/modules" {
            inherit (final) lib;
            pkgs = final;
          };
          wrap =
            package: policy:
            (mkNixPak {
              config = {
                imports = [
                  ./base.nix
                  policy
                ];
                app = { inherit package; };
                bubblewrap.env.TZ = config.time.timeZone;
              };
            }).config;

          # pressure-vessel hangs on a bus at any other path, and games look for Discord only at the second one.
          gameProfile = ''
            export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
            ln -sfn ${discordDir}/discord-ipc-0 "$XDG_RUNTIME_DIR/discord-ipc-0"
          '';
        in
        {
          discord-phoenix =
            (wrap (final.discord-phoenix.override {
              # The package's own sandbox would sit inside this one.
              useFHSEnv = false;
              # Not in the keyring, all of which it could then read.
              commandLineArgs = [
                "--secrets"
                "file"
              ];
            }) ./discord-phoenix.nix).env;

          heroic =
            (wrap (prev.heroic.override {
              extraPkgs = p: [ p.gamemode ];
              extraProfile = gameProfile;
            }) ./heroic.nix).env;

          helium = lib.makeOverridable (
            args:
            let
              # Without libpulse it falls back to ALSA, which has no configuration in the sandbox.
              helium = (final.callPackage "${inputs.helium}/helium.nix" args).overrideAttrs (old: {
                preFixup = old.preFixup + ''
                  gappsWrapperArgs+=(--prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ final.libpulseaudio ]}")
                '';
              });
            in
            (wrap helium ./helium.nix).env
          ) { };

          # nixpak's env cannot rewrite bin/imv, a script that names its own path.
          imv = final.symlinkJoin {
            inherit (prev.imv) name;
            meta.mainProgram = "imv";
            paths = [
              (wrap prev.imv ./imv.nix).script
              prev.imv
              prev.imv.man
            ];
          };

          mpv = (wrap prev.mpv ./mpv.nix).env;

          obs-studio = lib.makeOverridable (args: (wrap (prev.wrapOBS args) ./obs-studio.nix).env) { };

          steam = lib.makeOverridable (
            args:
            let
              steam = prev.steam.override (
                args
                // {
                  extraPkgs = p: [ p.gamemode ] ++ lib.optionals (args ? extraPkgs) (args.extraPkgs p);
                  extraProfile = gameProfile;
                }
              );
            in
            (wrap steam ./steam.nix).env // { inherit (steam) run; }
          ) { };
        };
    })
  ];

  # Discord's socket for Rich Presence, where games outside a sandbox look for it.
  systemd.user.tmpfiles.users.${myvars.identity.user}.rules = [
    "d %t/${discordDir} 0700 - - -"
    "L+ %t/discord-ipc-0 - - - - ${discordDir}/discord-ipc-0"
  ];

  # Devices for the sandboxes, never a keyboard: controllers and Bongo Cat's device as /dev/input, and
  # as hidraw security keys and the controllers of Sony (054C), Nintendo (057E) and Valve (28DE).
  systemd.tmpfiles.rules = map (dir: "d /dev/${dir} 0755 root root -") [
    "fido-hidraw"
    "gamepad-hidraw"
    "gamepad-input"
  ];
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*|js*", ENV{ID_INPUT_JOYSTICK}=="1", ENV{ID_INPUT_KEYBOARD}!="1", RUN+="${coreutils}/bin/ln -f $devnode /dev/gamepad-input/%k"
    ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="bongo-keys", RUN+="${coreutils}/bin/ln -f $devnode /dev/gamepad-input/%k"
    ACTION=="remove", SUBSYSTEM=="input", KERNEL=="event*|js*", RUN+="${coreutils}/bin/rm -f /dev/gamepad-input/%k"
    ACTION=="add", SUBSYSTEM=="hidraw", ENV{ID_FIDO_TOKEN}=="1", RUN+="${coreutils}/bin/ln -f $devnode /dev/fido-hidraw/%k"
    ACTION=="add", SUBSYSTEM=="hidraw", KERNELS=="*:054C:*|*:057E:*|*:28DE:*", RUN+="${coreutils}/bin/ln -f $devnode /dev/gamepad-hidraw/%k"
    ACTION=="remove", SUBSYSTEM=="hidraw", RUN+="${coreutils}/bin/rm -f /dev/fido-hidraw/%k /dev/gamepad-hidraw/%k"
  '';
}
