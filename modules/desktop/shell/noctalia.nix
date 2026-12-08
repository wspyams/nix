{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;

  cfg = config.modules.desktop.noctalia;
  toml = pkgs.formats.toml { };

  ipcCommands = lib.pipe (cfg.settings.widget or { }) [
    lib.attrValues
    (lib.concatMap (widget: lib.attrValues (widget.actions or { })))
    (map (action: lib.head (lib.splitString " " action)))
    (lib.subtractLists [
      "exec"
      "none"
    ])
    lib.unique
  ];

  crust = "#11111b";

  asDefaults = lib.mapAttrsRecursive (_: lib.mkDefault);

  baseline = {
    theme = {
      mode = "dark";
      source = "builtin";
      builtin = "Catppuccin";
      # The dark-mode unit in wayland.nix sets this preference.
      sync_color_scheme = false;
      templates.enable_community_templates = false;
    };

    shell = {
      font_family = "JetBrainsMono Nerd Font";
      setup_wizard_enabled = false;
      polkit_agent = true;
      # Apps from the launcher get their own systemd unit. Without it they live in Noctalia's
      # and die when it restarts, which every rebuild that changes it does.
      launch_apps_as_systemd_services = true;
      clipboard_enabled = true;
      screenshot.directory = "~/Pictures/Screenshots";
    };

    plugins = {
      auto_update = "none";
      source = [ ];
    };
    weather.enabled = false;
    audio.enable_sounds = false;

    wallpaper = {
      enabled = true;
      fill_color = crust;
      default.path = "color:${crust}";
    };

    lockscreen = {
      enabled = true;
      lock_before_suspend = true;
      grace_period_seconds = 0;
      allow_empty_password = false;
      fingerprint = false;
      transition = [ "fade" ];
      transition_duration = 300;
    };

    idle = {
      pre_action_fade_seconds = 0;
      behavior_order = [
        "lock"
        "screen-off"
      ];
      behavior = {
        lock = {
          enabled = true;
          action = "lock";
          timeout = 300;
        };
        screen-off = {
          enabled = true;
          action = "screen_off";
          timeout = 600;
        };
      };
    };

    notification = {
      follow_focused_output = true;
      border_color = "primary";
      border_width = 2;
    };
    osd.follow_focused_output = true;

    bar.default = {
      position = "top";
      thickness = 30;
      margin_ends = 8;
      margin_edge = 4;
      padding = 8;
      radius = 8;
      start = [
        "overview"
        "workspaces"
        "active_window"
      ];
      center = [ "clock" ];
      end = [
        "cpu"
        "memory"
        "temperature"
        "tray"
        "network"
        "volume"
        "notifications"
        "control-center"
        "session"
      ];
    };

    widget =
      let
        sysmon = stat: {
          type = "sysmon";
          inherit stat;
          visualization = "none";
          actions = {
            left = "exec kitty --app-id btop -e btop";
            right = "panel-toggle control-center system";
          };
        };
      in
      {
        overview = {
          type = "custom_button";
          custom_image = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake-white.svg";
          tooltip = "Overview";
          actions.left = "exec niri msg action toggle-overview";
        };
        active_window = {
          max_length = 400;
          title_scroll = "on_hover";
        };
        clock = {
          format = "{:%H:%M  %d %b}";
          tooltip_format = "{:%A, %d %B %Y}";
        };
        cpu = sysmon "cpu_usage";
        memory = sysmon "ram_pct";
        temperature = sysmon "cpu_temp";
      };

    control_center.shortcuts = [
      { type = "notification"; }
      { type = "caffeine"; }
      { type = "audio"; }
      { type = "mic_mute"; }
      { type = "wallpaper"; }
      { type = "session"; }
    ];
  };
in
{
  options.modules.desktop.noctalia = {
    settings = lib.mkOption {
      inherit (toml) type;
      default = { };
      description = "Noctalia's config.toml. Keys are in docs/user of the Noctalia source.";
    };

    configFile = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      description = "The generated config.toml. It only builds if Noctalia accepts it.";
    };
  };

  config = {
    modules.desktop.noctalia = {
      settings = asDefaults baseline;

      configFile =
        pkgs.runCommand "noctalia-config.toml"
          {
            nativeBuildInputs = [ config.programs.noctalia.package ];
            generated = toml.generate "config.toml" cfg.settings;
          }
          ''
            export HOME=$TMPDIR
            noctalia config validate "$generated" 2>&1 | tee report
            if grep -qE '(WARN|ERROR)' report; then
              echo "Noctalia does not accept this config" >&2
              exit 1
            fi
            for command in ${lib.escapeShellArgs ipcCommands}; do
              noctalia msg "$command" --help >/dev/null 2>&1 || {
                echo "Noctalia has no command $command" >&2
                exit 1
              }
            done
            cp "$generated" $out
          '';
    };

    programs.noctalia = {
      enable = true;
      systemd.enable = true;
    };

    hjem.users.${user}.xdg.config.files."noctalia/config.toml".source = cfg.configFile;
  };
}
