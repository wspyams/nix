{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;

  libraries = [
    pkgs.systemd
    pkgs.stdenv.cc.cc.lib
  ];
in
{
  boot.kernelPackages = inputs.chaotic.unrestrictedPackages.${system}.linuxPackages_cachyos-eac-bin;
  boot.kernelParams = [
    "lockdown=integrity"
    "module.sig_enforce=1"
    "amd_iommu=on"
    "intel_iommu=on"
    "iommu.passthrough=0"
    "sysctl.kernel.kexec_load_disabled=1"
  ];
  security.lsm = lib.mkForce [
    "landlock"
    "lockdown"
    "yama"
    "integrity"
    "bpf"
  ];

  environment.systemPackages = [
    inputs.epic-games-launcher.packages.${system}.epic-games-launcher
  ];
  # Performance Mode crashes with this extension
  environment.sessionVariables.VKD3D_DISABLE_EXTENSIONS = "VK_NV_raw_access_chains";

  programs.nix-ld = { inherit libraries; };
  systemd.tmpfiles.rules = [
    "d /usr/local/bin 0755 root root -"
    "d /usr/lib/systemd/system/sockets.target.d 0755 root root -"
  ];
  systemd.sockets.easyanticheat_eos = {
    wantedBy = [ "sockets.target" ];
    socketConfig.ListenSequentialPacket = "@easyanticheat_eos";
  };
  systemd.services.easyanticheat_eos = {
    description = "Easy Anti-Cheat (Epic Online Services)";
    requires = [ "easyanticheat_eos.socket" ];
    startLimitIntervalSec = 10;
    startLimitBurst = 20;
    unitConfig.ConditionPathExists = "/usr/local/bin/easyanticheat_eos";
    environment = {
      EAC_MODE_SERVICE = "1";
      NIX_LD = pkgs.stdenv.cc.bintools.dynamicLinker;
      NIX_LD_LIBRARY_PATH = lib.makeLibraryPath libraries;
    };
    serviceConfig = {
      ExecStart = "/usr/local/bin/easyanticheat_eos";
      Type = "notify";
      NonBlocking = true;
      TimeoutStartSec = 10;
    };
  };
}
