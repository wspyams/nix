{ self }:
let
  inputs = import ../.tack // {
    inherit self;
  };
  inherit (inputs.nixpkgs) lib;

  nixpkgsConfig.allowUnfree = true;

  modules = lib.filter (file: baseNameOf file != "flake.nix") (
    lib.concatMap inputs.import-tree.leaves [
      ./x86_64-linux
      ../vars
      ../nixos-installer
    ]
  );
in
inputs.flake-parts.lib.mkFlake { inherit inputs; } (
  { config, ... }:
  {
    imports = modules;

    options.mylib = lib.mkOption {
      type = lib.types.raw;
      readOnly = true;
      description = "Functions from lib/, also passed to every host.";
      default = import ../lib {
        inherit inputs nixpkgsConfig;
        myvars = {
          inherit (config)
            identity
            displays
            servers
            private
            ;
        };
      };
    };

    # flake-parts looks for a flake input called nixpkgs; with tack there is none.
    config.perSystem =
      { system, ... }:
      {
        _module.args.pkgs = import inputs.nixpkgs {
          inherit system;
          config = nixpkgsConfig;
        };
      };
  }
)
