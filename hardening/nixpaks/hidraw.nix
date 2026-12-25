{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.hidrawDir = lib.mkOption {
    type = lib.types.str;
    description = "Folder on the host with the hidraw devices that the app may use";
  };

  config.bubblewrap = {
    bind.dev = [ config.hidrawDir ];
    bind.ro = [
      "/run/udev/control"
      "/run/udev/data"
      "/sys/bus"
      "/sys/class"
      "/sys/devices"
    ];

    # nixpak has no option for symlinks. They go last, when /dev exists.
    package = pkgs.writeShellScriptBin "bwrap" ''
      args=()
      for arg; do
        if [[ $arg == -- && -z ''${done-} ]]; then
          done=1
          for n in {0..63}; do
            args+=(--symlink "${config.hidrawDir}/hidraw$n" "/dev/hidraw$n")
          done
        fi
        args+=("$arg")
      done
      exec ${lib.getExe pkgs.bubblewrap} "''${args[@]}"
    '';
  };
}
