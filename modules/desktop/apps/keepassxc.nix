{ myvars, pkgs, ... }:
let
  inherit (myvars.identity) user;
in
{
  hjem.users.${user} = {
    packages = [ pkgs.keepassxc ];

    # KeePassXC writes this only for browsers it knows, and Helium is not one.
    xdg.config.files."net.imput.helium/NativeMessagingHosts/org.keepassxc.keepassxc_browser.json".text =
      builtins.toJSON
        {
          name = "org.keepassxc.keepassxc_browser";
          description = "KeePassXC integration with native messaging support";
          type = "stdio";
          path = "${pkgs.keepassxc}/bin/keepassxc-proxy";
          allowed_origins = [
            "chrome-extension://pdffhmdngciaglkoonimfcmckehcpafo/"
            "chrome-extension://oboonakemofpalcgghocfoadofidjkkk/"
          ];
        };
  };
}
