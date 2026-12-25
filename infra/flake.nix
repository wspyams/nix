{
  description = "Infrastructure outside NixOS";

  outputs =
    { self }:
    let
      main = import ../lib/sub-flake.nix self;
      inherit (main.nixosConfigurations.cloud) pkgs;
      tofu = pkgs.opentofu.withPlugins (p: [ p.cloudflare_cloudflare ]);
    in
    {
      devShells.x86_64-linux.default = pkgs.mkShellNoCC { packages = [ tofu ]; };
    };
}
