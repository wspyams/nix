{
  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;

    # With any setting here, Sunshine reads its config from the store: ~/.config/sunshine/sunshine.conf
    # is ignored and the web UI cannot save settings.
    settings = {
      # Only localhost may open the web UI
      origin_web_ui_allowed = "pc";
      # 2: encryption is mandatory, clients without it are rejected
      lan_encryption_mode = 2;
      wan_encryption_mode = 2;
    };
  };
}
