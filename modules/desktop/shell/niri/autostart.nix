# Noctalia is a systemd user service: spawning it here would start it twice.
{ ... }:
{
  modules.desktop.niri.sections.autostart = ''
    hotkey-overlay {
        skip-at-startup
    }
  '';
}
