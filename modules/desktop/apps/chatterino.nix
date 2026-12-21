{
  config,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;

  chatterino = pkgs.writeShellApplication {
    name = "chatterino";
    text = ''
      settings="$HOME/.local/share/chatterino/Settings/settings.json"
      key=$(cat ${config.age.secrets.image-uploader-key.path})
      oauth=$(cat ${config.age.secrets.chatterino-oauth.path})

      restore() {
        sed -i \
          -e "s|$key|@IMAGE_UPLOADER_KEY@|g" \
          -e "s|$oauth|@TWITCH_OAUTH_TOKEN@|g" \
          "$settings"
      }
      trap restore EXIT

      rm -f "$settings"
      mkdir -p "$(dirname "$settings")"
      sed \
        -e "s|@IMAGE_UPLOADER_KEY@|$key|" \
        -e "s|@TWITCH_OAUTH_TOKEN@|$oauth|" \
        ${./chatterino/settings.json} > "$settings"

      QT_QPA_PLATFORM=wayland ${pkgs.chatterino7}/bin/chatterino "$@"
    '';
  };

  chatterino7 = pkgs.symlinkJoin {
    name = "chatterino7";
    paths = [ pkgs.chatterino7 ];
    postBuild = ''
      rm $out/bin/chatterino
      ln -s ${chatterino}/bin/chatterino $out/bin/chatterino
    '';
  };
in
{
  age.secrets.image-uploader-key = {
    file = mylib.secretFile "image-uploader.age";
    owner = user;
  };

  age.secrets.chatterino-oauth = {
    file = mylib.secretFile "chatterino-oauth.age";
    owner = user;
  };

  hjem.users.${user} = {
    packages = [ chatterino7 ];
    xdg.data.files."chatterino/Settings/settings.json" = {
      source = ./chatterino/settings.json;
      type = "copy";
      permissions = "0644";
    };
  };
}
