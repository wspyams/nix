{
  config,
  lib,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;
  inherit (myvars.displays) side;

  configText = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (
      name: text: "// modules/desktop/shell/niri/${name}.nix\n${text}"
    ) config.modules.desktop.niri.sections
  );

  configFile =
    pkgs.runCommand "niri-config.kdl"
      {
        nativeBuildInputs = [
          config.programs.niri.package
          pkgs.noctalia
        ];
        generated = pkgs.writeText "config.kdl" configText;
      }
      ''
        niri validate --config "$generated"
        # Niri does not know what it spawns, so a misspelled Noctalia command would only
        # show up as a dead key.
        grep -oP 'spawn "noctalia" "msg" "\K[^"]+' "$generated" | sort -u | while read -r command; do
          noctalia msg "$command" --help >/dev/null 2>&1 || {
            echo "Noctalia has no command $command" >&2
            exit 1
          }
        done
        cp "$generated" $out
      '';
in
{
  imports = mylib.scanPaths ./.;

  options.modules.desktop.niri.sections = lib.mkOption {
    type = lib.types.attrsOf lib.types.lines;
    default = { };
    description = "KDL for ~/.config/niri/config.kdl, one entry per concern.";
  };

  config = {
    programs.niri.enable = true;

    hjem.users.${user} = {
      packages = [
        pkgs.xwayland-satellite
        pkgs.wl-clipboard
        (pkgs.writeShellApplication {
          name = "niri-toggle-side-output";
          runtimeInputs = [
            config.programs.niri.package
            pkgs.jq
          ];
          text = ''
            if niri msg --json outputs | jq -e '.["${side.output}"].logical == null' >/dev/null; then
              niri msg output ${side.output} on
            else
              niri msg output ${side.output} off
            fi
          '';
        })
      ];

      xdg.config.files."niri/config.kdl".source = configFile;
    };
  };
}
