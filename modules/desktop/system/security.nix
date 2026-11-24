{
  inputs,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user secretsRepo;
in
{
  hjem.users.${user}.packages = [
    inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
  environment.sessionVariables.AGENIX_RULES = "${secretsRepo}/agenix-rules.nix";
}
