{
  config,
  inputs,
  pkgs,
  ...
}:
let
  chaotic = inputs.chaotic.unrestrictedPackages.${pkgs.stdenv.hostPlatform.system};
  eac = inputs.self.nixosConfigurations.home-eac.config.system;
  inherit (inputs.self.nixosConfigurations.home-eac.config.boot) kernelParams;
  inherit (eac.boot.loader) kernelFile initrdFile;
  files = pkgs.linkFarm "cachyos-eac-esp" {
    "EFI/cachyos-eac/systemd-bootx64.efi" =
      "${chaotic.systemd-boot-cachyos-signed}/systemd-bootx64.efi.signed";
    "EFI/cachyos-eac/${kernelFile}" = "${eac.build.kernel}/${kernelFile}";
    "EFI/cachyos-eac/${initrdFile}" = "${eac.build.initialRamdisk}/${initrdFile}";
    "loader/entries/cachyos-eac.conf" = pkgs.writeText "cachyos-eac.conf" ''
      title   NixOS (EAC)
      linux   /EFI/cachyos-eac/${kernelFile}
      initrd  /EFI/cachyos-eac/${initrdFile}
      options init=${eac.build.toplevel}/init ${toString kernelParams}
    '';
  };
in
{
  environment.systemPackages = [ pkgs.efibootmgr ];
  system.activationScripts.cachyos-eac = {
    deps = [ "specialfs" ];
    text = "${pkgs.rsync}/bin/rsync -rL --checksum ${files}/ ${config.boot.loader.efi.efiSysMountPoint}/";
  };
}
