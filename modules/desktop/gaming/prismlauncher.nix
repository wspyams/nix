{
  config,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;

  mods = lib.importJSON ./prismlauncher/mods.json;

  fabric = minecraft: [
    {
      uid = "net.minecraft";
      version = minecraft;
      important = true;
    }
    {
      uid = "net.fabricmc.fabric-loader";
      version = "0.20.1";
    }
  ];

  # These mods run on newer Java than the 8 that Mojang lists for 1.16.1.
  java21 = {
    JavaPath = "${pkgs.jdk21}/bin/java";
    IgnoreJavaCompatibility = true;
    JvmArgs = "-XX:+UseZGC -XX:+ZGenerational";
  };

  options116 = {
    version = 2567;
    autoJump = false;
    bobView = false;
    enableVsync = false;
    maxFps = 260;
    narrator = 0;
    rawMouseInput = true;
    renderDistance = 12;
    skipMultiplayerWarning = true;
    soundCategory_music = "0.0";
    tutorialStep = "none";
  };

  instances = {
    bedwars = {
      name = "Bedwars 1.8.9";
      components = [
        {
          uid = "net.minecraft";
          version = "1.8.9";
          important = true;
        }
        {
          uid = "net.minecraftforge";
          version = "11.15.1.2318";
        }
      ];
      settings = {
        JavaPath = "${pkgs.jdk8}/bin/java";
        JvmArgs = "-XX:+UseG1GC";
        MaxMemAlloc = 4096;
      };
      seed."options.txt" = toOptions {
        bobView = false;
        enableVsync = false;
        fancyGraphics = false;
        gamma = "1.0";
        maxFps = 260;
        renderClouds = false;
        renderDistance = 8;
        soundCategory_music = "0.0";
        useVbo = true;
      };
    };

    rsg = {
      name = "RSG 1.16.1";
      components = fabric "1.16.1";
      settings = java21 // {
        MaxMemAlloc = 8192;
      };
      seed = {
        # The leaderboard rules (A.1.4.b) allow gamma up to 5.0.
        "options.txt" = toOptions (options116 // { gamma = "5.0"; });
        "config/mcsr/seedqueue.json" = builtins.toJSON { maxCapacity = 4; };
      };
    };

    ranked = {
      name = "MCSR Ranked";
      components = fabric "1.16.1";
      settings = java21 // {
        MaxMemAlloc = 4096;
      };
      seed."options.txt" = toOptions (options116 // { gamma = "1.0"; });
    };

  };

  toOptions = lib.generators.toKeyValue {
    mkKeyValue = lib.generators.mkKeyValueDefault { } ":";
  };

  instanceDir = id: "PrismLauncher/instances/${id}";
in
{
  config = lib.mkIf config.modules.desktop.gaming.enable {
    hjem.users.${user} = {
      # jdk25 stays in the profile for ZogBattle, which Prism manages outside Nix.
      packages = [
        pkgs.jdk25
        pkgs.prismlauncher
      ];

      xdg.data.files = lib.concatMapAttrs (
        id: instance:
        {
          # Copies, because Prism writes to both. Activation resets them.
          "${instanceDir id}/instance.cfg" = {
            type = "copy";
            permissions = "644";
            text = lib.generators.toINI { } {
              General = {
                ConfigVersion = "1.3";
                InstanceType = "OneSix";
                inherit (instance) name;
                OverrideJavaLocation = true;
                OverrideJavaArgs = true;
                OverrideMemory = true;
                MinMemAlloc = 1024;
                OverridePerformance = true;
                EnableFeralGamemode = true;
              }
              // instance.settings;
            };
          };
          "${instanceDir id}/mmc-pack.json" = {
            type = "copy";
            permissions = "644";
            text = builtins.toJSON {
              formatVersion = 1;
              inherit (instance) components;
            };
          };
        }
        // lib.mapAttrs' (
          name: mod:
          lib.nameValuePair "${instanceDir id}/minecraft/mods/${name}.jar" {
            source = pkgs.fetchurl (mod // { name = "${name}.jar"; });
          }
        ) mods.${id}
      ) instances;
    };

    # Copied once: the game keeps keybinds and later changes in these files.
    systemd.user.tmpfiles.users.${user}.rules = lib.concatLists (
      lib.mapAttrsToList (
        id: instance:
        lib.concatLists (
          lib.mapAttrsToList (path: text: [
            "C %h/.local/share/${instanceDir id}/minecraft/${path} 0644 - - - ${pkgs.writeText (baseNameOf path) text}"
            # C keeps the read-only mode of the store file.
            "z %h/.local/share/${instanceDir id}/minecraft/${path} 0644 - - - -"
          ]) instance.seed
        )
      ) instances
    );
  };
}
