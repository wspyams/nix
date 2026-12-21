{ myvars, pkgs, ... }:
let
  inherit (myvars.identity) user;
in
{
  hjem.users.${user}.packages = [
    (pkgs.nemo-with-extensions.override {
      useDefaultExtensions = false;
      extensions = [ pkgs.nemo-fileroller ];
    })
  ];

  xdg.mime.defaultApplications."inode/directory" = "nemo.desktop";
}
