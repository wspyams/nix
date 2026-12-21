{ inputs, ... }:
{
  imports = [ inputs.helium.nixosModules.default ];

  programs.helium = {
    enable = true;

    flags = [
      "--enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL,VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks"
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
