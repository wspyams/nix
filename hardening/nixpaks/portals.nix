{
  config,
  lib,
  sloth,
  ...
}:
let
  portal = "org.freedesktop.portal";
  object = "/org/freedesktop/portal/desktop";
in
{
  options.portals = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Desktop portals that the app may call, such as FileChooser";
  };

  config = {
    dbus = {
      enable = true;
      rules.call."${portal}.Desktop" =
        map (name: "${portal}.${name}.*@${object}") ([ "Settings" ] ++ config.portals)
        ++ [
          "org.freedesktop.DBus.Introspectable.Introspect@${object}"
          "org.freedesktop.DBus.Properties.*@${object}"
          "${portal}.Request.*@${object}/*"
          "${portal}.Session.*@${object}/*"
        ];
      rules.broadcast."${portal}.Desktop" = [ "@${object}/*" ];
    };

    bubblewrap = {
      # Files picked in the file chooser.
      bind.rw = lib.optional (lib.elem "FileChooser" config.portals) [
        (sloth.concat' sloth.runtimeDir "/doc/by-app/${config.flatpak.appId}")
        (sloth.concat' sloth.runtimeDir "/doc")
      ];
      bind.ro = [
        "/run/current-system/sw/share/icons"
        "/run/current-system/sw/share/themes"
      ];
      env = {
        GTK_THEME = sloth.envOr "GTK_THEME" "Adwaita:dark";
        GTK_USE_PORTAL = "1";
        NIXOS_OZONE_WL = "1";
        NIXOS_XDG_OPEN_USE_PORTAL = "1";
        XDG_CURRENT_DESKTOP = sloth.envOr "XDG_CURRENT_DESKTOP" "niri";
        XDG_DATA_DIRS = "/run/current-system/sw/share";
      };
    };
  };
}
