{
  config,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user home;

  amp = pkgs.writeShellApplication {
    name = "amp";
    text = ''
      secret=${config.age.secrets.amp-api-key.path}

      AMP_API_KEY="$(< "$secret")"
      export AMP_API_KEY
      exec ${pkgs.amp-cli}/bin/amp "$@"
    '';
  };
in
{
  age.secrets.amp-api-key = {
    file = mylib.secretFile "amp-api-key.age";
    owner = user;
    mode = "0400";
  };

  hjem.users.${user} = {
    packages = [ amp ];

    xdg.config.files."amp/settings.json".text = ''
      {
        "amp.updates.mode": "disabled",
        "amp.runner.autoUpdate.enabled": false
      }
    '';
  };

  systemd.user.services.amp-runner = {
    description = "Amp CLI runner";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${amp}/bin/amp --no-tui --runner-id ${config.networking.hostName}";
      WorkingDirectory = home;
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
