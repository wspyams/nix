# nixpkgs#600743 at dba26c6, without its macOS part.
final: _: {
  discord-phoenix = final.callPackage ./discord-phoenix/package.nix { };
}
