{
  inputs,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;
in
{
  # Only the system can write policies, which it takes from the users of hjem.
  imports = [ inputs.nixium.nixosModules.default ];
  hjem.extraModules = [ inputs.nixium.hjemModules.default ];

  hjem.users.${user}.programs.nixium.helium = {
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
