{ inputs, ... }:
{
  imports = [ inputs.git-hooks.flakeModule ];

  systems = [ "x86_64-linux" ];

  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      formatter = pkgs.nixfmt;

      pre-commit.settings = {
        package = pkgs.prek;
        hooks = {
          nixfmt.enable = true;
          gitleaks.enable = true;
          check-merge-conflicts.enable = true;
        };
      };

      devShells.default = pkgs.mkShell {
        inherit (config.pre-commit) shellHook;
        packages = config.pre-commit.settings.enabledPackages ++ [
          inputs.agenix.packages.${system}.default
          pkgs.ssh-to-age
          pkgs.mkpasswd
          pkgs.just
          pkgs.tack
        ];
      };
    };

  flake.templates =
    builtins.mapAttrs
      (name: description: {
        path = ../../templates + "/${name}";
        inherit description;
      })
      {
        node-go = "Node.js, pnpm and Go with the Docker CLI";
        rust = "Rust, with cmake and pkg-config for crates that build C code";
        cpp = "C++ with CMake, Ninja and clang-tools";
      };
}
