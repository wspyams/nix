{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [ inputs.nixium.nixosModules.default ];

  programs.nixium.helium = {
    enable = true;
    package = pkgs.nixpaks.helium;

    flags = [
      "--enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL,VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks,SecretPortalKeyProviderUseForEncryption"
    ];

    autofill.passwords = false;
    policies = {
      BrowserSignin = "off";
      Sync = false;
      Spellcheck = true;
      SpellcheckLanguage = [ "en-US" ];
    };

    extensions = lib.genAttrs [
      "bpaoeijjlplfjbagceilcgbkcdjbomjd" # TTV LOL PRO
      "hlepfoohegkhhmjieoechaddaejaokhf" # Refined GitHub
      "jinjaccalgkegednnccohejagnlnfdag" # Violentmonkey
      "knaojofdcidpejbfbbocamfcngmlbjjb" # Lurkr
      "lppmekppnliemjclknbagdhoocikieoi" # 7TV
      "mmioliijnhnoblpgimnlajmefafdfilb" # Shazam
      "oboonakemofpalcgghocfoadofidjkkk" # KeePassXC-Browser
    ] (_: { });
  };
}
