{ pkgs, ... }:

{
  languages.cplusplus.enable = true;

  packages = [
    pkgs.cmake
    pkgs.ninja
    pkgs.pkg-config
    pkgs.gdb
    pkgs.clang-tools
  ];

  env = {
    CMAKE_GENERATOR = "Ninja";
    CMAKE_EXPORT_COMPILE_COMMANDS = "ON"; # compile_commands.json for clangd
  };
}
