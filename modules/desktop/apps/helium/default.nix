{
  inputs,
  mylib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user;
in
{
  # Only the system can write policies, which it takes from the users of hjem.
  imports = [ inputs.nixium.nixosModules.default ] ++ mylib.scanPaths ./.;

  # The unsafe module is only for the styles of Stylus. Never set `websites` here: a mistake there logs out of every website.
  hjem.extraModules = [ inputs.nixium.unsafe.hjemModules.default ];

  hjem.users.${user}.programs.nixium.helium = {
    enable = true;
    package = pkgs.nixpaks.helium;

    flags = [
      "--enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL,VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks,SecretPortalKeyProviderUseForEncryption"
    ];

    # Also keeps the logins that websites tie to the session.
    startup = "last-session";

    policies = {
      BrowserSignin = 0;
      SyncDisabled = true;
      PasswordManagerEnabled = false;
      SpellcheckEnabled = true;
      SpellcheckLanguage = [ "en-US" ];
    };
  };
}
