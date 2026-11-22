{ sourceInfo, ... }:
let
  main = (import ../flake.nix).outputs { self = main // sourceInfo; };
in
main
