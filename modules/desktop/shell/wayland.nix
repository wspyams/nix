{ myvars, pkgs, ... }:
let
  inherit (myvars.identity) user;
in
{
  security.rtkit.enable = true;
  security.polkit.enable = true;
  security.polkit.enablePkexecWrapper = true;

  programs.dconf.enable = true;
  environment.systemPackages = [
    pkgs.gsettings-desktop-schemas
    (pkgs.catppuccin-gtk.override {
      variant = "mocha";
      accents = [ "mauve" ];
    })
    pkgs.p7zip
  ];

  services = {
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
      wireplumber.enable = true;
    };
    dbus.enable = true;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    GTK_THEME = "catppuccin-mocha-mauve-standard";
    QT_STYLE_OVERRIDE = "Adwaita-Dark";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    MOZ_ENABLE_WAYLAND = "1";
    QT_QPA_PLATFORM = "wayland";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
  };

  hjem.users.${user}.xdg.config.files = {
    "gtk-3.0/settings.ini".text = ''
      [Settings]
      gtk-application-prefer-dark-theme=1
      gtk-theme-name=catppuccin-mocha-mauve-standard
    '';
    "gtk-4.0/settings.ini".text = ''
      [Settings]
      gtk-application-prefer-dark-theme=1
      gtk-theme-name=catppuccin-mocha-mauve-standard
    '';
  };

  systemd.user.services.dark-mode = {
    description = "Request dark mode preference to XDG portals";
    after = [ "graphical-session.target" ];
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.glib}/bin/gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'";
      ExecStartPost = "${pkgs.glib}/bin/gsettings set org.gnome.desktop.interface gtk-theme 'catppuccin-mocha-mauve-standard'";
    };
  };
}
