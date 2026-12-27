{
  inputs,
  lib,
  myvars,
  ...
}:
let
  inherit (myvars.identity) user;

  catppuccin = "${inputs.catppuccin-userstyles}/styles";

  # With the code that Stylus compiles, these are over the 64 KiB that nixium can write, and one that
  # it refuses holds back all others. They are only in the profile.
  tooLarge = [
    "alternativeto"
    "bstats"
    "canvas-lms"
    "chess.com"
    "claude"
    "duckduckgo"
    "formative"
    "go.dev"
    "google"
    "google-photos"
    "grabify"
    "jisho"
    "mdn"
    "stack-overflow"
    "wiki.nixos.org"
    "wikipedia"
  ];
in
{
  hjem.users.${user}.programs.nixium.helium.extensions.stylus = {
    enable = true;
    settings = {
      patchCsp = true;
      updateInterval = 24;
      updateOnlyEnabled = true;
    };

    styles =
      lib.genAttrs (lib.subtractLists tooLarge (lib.attrNames (builtins.readDir catppuccin))) (name: {
        source = "${catppuccin}/${name}/catppuccin.user.less";
        variables = {
          lightFlavor = "mocha";
          darkFlavor = "mocha";
          accentColor = "mauve";
        };
      })
      // {
        "YouTube without Shorts" = {
          id = 1;
          sections = [
            {
              code = "ytd-rich-shelf-renderer[is-shorts], ytd-reel-shelf-renderer { display: none !important; }";
              domains = [ "youtube.com" ];
            }
          ];
        };
        # See docs/workarounds.md
        "YouTube backgrounds for Catppuccin" = {
          id = 2;
          sections = [
            {
              code = ''
                html[dark],
                html[dark] ytd-app,
                html[dark] #background.ytd-masthead,
                html[dark] #skip-navigation.ytd-masthead,
                html[dark] #contentContainer.tp-yt-app-drawer,
                html[dark] #guide-content.ytd-app,
                html[dark] [class*="ytGridShelfViewModelGridShelfB"] {
                  background: #1e1e2e !important;
                }
              '';
              domains = [ "youtube.com" ];
            }
          ];
        };
      };
  };
}
