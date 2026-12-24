{
  inputs,
  lib,
  mylib,
  ...
}:
{
  age.secrets = lib.mapAttrs' (
    file: _: lib.nameValuePair (lib.removeSuffix ".age" file) { file = mylib.secretFile "bot/${file}"; }
  ) (removeAttrs (builtins.readDir "${inputs.secrets}/bot") [ "feed-ca-key.age" ]);
  services.botStack.secretsDir = "/run/agenix";
}
