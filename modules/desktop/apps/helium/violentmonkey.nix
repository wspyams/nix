{ inputs, myvars, ... }:
let
  inherit (myvars.identity) user;
in
{
  hjem.users.${user}.programs.nixium.helium.extensions.violentmonkey = {
    enable = true;
    # What a script has stored belongs to its ID
    scripts = {
      cs-rin-enhanced = {
        id = 9001;
        source = "${inputs.cs-rin-enhanced}/cs-rin-ru-enhanced-mod.user.js";
      };
      cs-rin-enhanced-external = {
        id = 9002;
        source = "${inputs.cs-rin-enhanced-external}/CS-RIN-RU-ENHANCED-external.user.js";
      };
      cs-rin-hover-preview = {
        id = 9003;
        source = inputs.cs-rin-hover-preview;
      };
    };
    libraries."https://cs.rin.ru/forum/assets/javascript/jquery-3.7.1.min.js" = inputs.jquery;
  };
}
