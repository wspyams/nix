{
  config,
  lib,
  pkgs,
  ...
}:
{
  systemd.services.assistant-browser-host = {
    environment.ASSISTANT_BROWSER_HEADLESS = "off";
    # Without 96 dpi Chrome scales by a fraction, and its window never gets the exact size that the backend needs.
    serviceConfig.ExecStart = lib.mkForce "${pkgs.xvfb-run}/bin/xvfb-run -a -s '-screen 0 1440x1000x24 -dpi 96' ${lib.getExe' config.services.assistant.package "assistant-browser-host"}";
  };
}
