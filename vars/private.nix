{ inputs, lib, ... }:
{
  options.private = lib.mkOption {
    type = lib.types.attrs;
    readOnly = true;
    default = import "${inputs.secrets}/private.nix";
    description = "Addresses that are not public, from nix-secrets.";
  };
}
