{
  inputs,
  myvars,
  nixpkgsConfig,
}:
let
  mylib = {
    overlays = inputs.nixpkgs.lib.attrValues (import ../overlays { inherit inputs; });

    # Every module directly in a folder: its .nix files, and its subfolders that have a default.nix
    scanPaths =
      dir:
      let
        inherit (inputs.nixpkgs) lib;
        isModule =
          name: type:
          if type == "directory" then
            builtins.pathExists (dir + "/${name}/default.nix")
          else
            lib.hasSuffix ".nix" name && name != "default.nix";
      in
      map (name: dir + "/${name}") (lib.attrNames (lib.filterAttrs isModule (builtins.readDir dir)));

    secretFile =
      file:
      builtins.path {
        path = "${inputs.secrets}/${file}";
        name = baseNameOf file;
      };

    nixosSystem =
      { modules }:
      inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs mylib myvars; };
        modules = [ { nixpkgs.config = nixpkgsConfig; } ] ++ modules;
      };
  };
in
mylib
