{
  config,
  lib,
  pkgs,
  ...
}:
{
  systemd.services.assistant-browser-host = {
    environment.ASSISTANTBROWSERHEADLESS = "off";
    serviceConfig.ExecStart = lib.mkForce "${pkgs.xvfb-run}/bin/xvfb-run -a -s '-screen 0 1440x1000x24' ${lib.getExe' config.services.assistant.package "assistant-browser-host"}";
  };
}
