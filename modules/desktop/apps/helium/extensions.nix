{ myvars, ... }:
let
  inherit (myvars.identity) user;
in
{
  hjem.users.${user}.programs.nixium.helium = {
    extensions = {
      keepassxc-browser = {
        enable = true;
        pinned = true;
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

      control-panel-for-twitter.enable = true;
      faststream.enable = true;
      ublacklist.enable = true;
      fmhy-safeguard.enable = true;
    };

    # assign SIH the sites it needs and nothing more
    policies.ExtensionSettings.cmeakgjggjdlcpncigglobpjbkabhmjl = {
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
}
