{
  inputs,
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

  # The unsafe module is only for `storage.indexedDB`. Never set `websites` here: a mistake there logs out of every website.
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

      # Steam Inventory Helper asks for every site. Here, because `extensions` has no option for its limits.
      ExtensionSettings.cmeakgjggjdlcpncigglobpjbkabhmjl = {
        installation_mode = "normal_installed";
        update_url = "https://clients2.google.com/service/update2/crx?prodversion=999";
        toolbar_pin = "default_unpinned";
        runtime_blocked_hosts = [ "*://*" ];
        runtime_allowed_hosts = [
          "*://*.steamcommunity.com"
          "*://*.steampowered.com"
          "*://*.steamstatic.com"
          "*://steamcommunity-a.akamaihd.net"
          # Its own servers, for prices and accounts
          "*://*.sih.app"
          "*://*.sih-db.com"
          "*://*.sihrep.com"
          "*://*.steaminventoryhelper.com"
        ];
      };
    };

    # Removing an entry deletes the extension with its data.
    extensions = {
      keepassxc-browser = {
        enable = true;
        pinned = true;
      };
      dark-reader = {
        enable = true;
        pinned = true;
        settings = {
          fetchNews = false;
          # Catppuccin Mocha, for the sites that its styles do not cover
          theme = {
            darkSchemeBackgroundColor = "#1e1e2e";
            darkSchemeTextColor = "#cdd6f4";
          };
        };
      };
      consent-o-matic.enable = true;
      indie-wiki-buddy.enable = true;
      mmioliijnhnoblpgimnlajmefafdfilb = { }; # Shazam

      # YouTube
      sponsorblock = {
        enable = true;
        settings = {
          showDonationLink = false;
          showUpsells = false;
        };
      };
      dearrow = {
        enable = true;
        settings = {
          showDonationLink = false;
          showUpsells = false;
        };
      };
      return-youtube-dislike = {
        enable = true;
        settings.hidePremiumTeaser = true;
      };

      # Twitch
      "7tv".enable = true;
      ttv-lol-pro.enable = true;
      knaojofdcidpejbfbbocamfcngmlbjjb = { }; # Lurkr

      # GitHub and Steam
      refined-github.enable = true;
      augmented-steam.enable = true;
      steamdb.enable = true;
      ngonfifpkpeefnhelnfdkficaiihklid = { }; # ProtonDB for Steam

      # Roblox
      rovalra-roblox-improved.enable = true;
      btroblox.enable = true;

      # From fmhy.net
      control-panel-for-twitter.enable = true;
      faststream.enable = true;
      ublacklist.enable = true;
      fmhy-safeguard.enable = true;

      # Stylus, by ID because only that has `storage`
      clngdbkpkpeebahjckkjfobafhncgmne.storage = {
        sync.settings = {
          patchCsp = true;
          updateInterval = 24;
          updateOnlyEnabled = true;
        };
        # New keys have to be negative
        indexedDB.stylish.styles."-1" = {
          name = "YouTube without Shorts";
          enabled = true;
          sections = [
            {
              code = "ytd-rich-shelf-renderer[is-shorts], ytd-reel-shelf-renderer { display: none !important; }";
              domains = [ "youtube.com" ];
            }
          ];
        };
        # See docs/workarounds.md
        indexedDB.stylish.styles."-2" = {
          name = "YouTube backgrounds for Catppuccin";
          enabled = true;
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
  };
}
