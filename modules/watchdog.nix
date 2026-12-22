{
  systemd.settings.Manager.RuntimeWatchdogSec = "30s";
  boot.kernel.sysctl."kernel.panic" = 20;
  services.journald.settings.Journal.SyncIntervalSec = "5s";
}
