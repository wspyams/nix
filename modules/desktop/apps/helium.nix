{ inputs, pkgs, ... }:
{
  imports = [ inputs.helium.nixosModules.default ];

  programs.helium = {
    enable = true;
    package = pkgs.nixpaks.helium;

    flags = [
      "--enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL,VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks,SecretPortalKeyProviderUseForEncryption"
    ];

    policies = {
      BrowserSignin = 0;
      SyncDisabled = true;
      PasswordManagerEnabled = false;
      SpellcheckEnabled = true;
      SpellcheckLanguage = [ "en-US" ];
    };
  };
}
