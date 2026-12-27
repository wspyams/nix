{
  inputs,
  lib,
  myvars,
  ...
}:
let
  inherit (myvars.identity) user;

  styles = "${inputs.catppuccin-userstyles}/styles";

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

  chosen = {
    lightFlavor = "mocha";
    darkFlavor = "mocha";
    accentColor = "mauve";
  };

  toOption =
    text:
    let
      parts = lib.splitString ":" (lib.removeSuffix "*" text);
    in
    {
      name = lib.head parts;
      label = lib.last parts;
      value = lib.head parts;
    };

  # What Stylus makes of `@var <type> <name> "<label>" <value>`
  toVar =
    line:
    let
      parts = builtins.match "@var ([a-z]+) ([^ ]+) \"([^\"]*)\" (.*)" line;
      type = lib.elemAt parts 0;
      name = lib.elemAt parts 1;
      text = lib.elemAt parts 3;
      list = lib.fromJSON (if type == "range" then lib.replaceStrings [ "'" ] [ "\"" ] text else text);
      number = lib.elemAt (lib.filter (item: !lib.isString item) list);
    in
    lib.nameValuePair name (
      {
        inherit name type;
        label = lib.elemAt parts 2;
        value = chosen.${name} or null;
      }
      // {
        select = {
          default = (toOption (lib.findFirst (lib.hasSuffix "*") (lib.head list) list)).name;
          options = map toOption list;
        };
        checkbox.default = text;
        text.default = lib.removePrefix "\"" (lib.removeSuffix "\"" text);
        range = {
          default = number 0;
          min = number 1;
          max = number 2;
          step = number 3;
          units = lib.findFirst lib.isString null list;
        };
      }
      .${type}
    );

  toStyle =
    directory:
    let
      code = lib.readFile "${styles}/${directory}/catppuccin.user.less";
      header = lib.splitString "\n" (lib.head (lib.splitString "==/UserStyle==" code));
      metadata = lib.listToAttrs (
        lib.concatMap (
          line:
          let
            field = builtins.match "@([a-zA-Z]+) +(.*)" line;
          in
          lib.optional (field != null && lib.head field != "var") (
            lib.nameValuePair (lib.head field) (lib.last field)
          )
        ) header
      );
    in
    {
      inherit (metadata) author description name;
      enabled = true;
      sourceCode = code;
      originalDigest = builtins.hashString "sha1" code;
      updateUrl = metadata.updateURL;
      usercssData = metadata // {
        # Every start writes this file's code again but leaves what Stylus compiled. With a low version,
        # Stylus takes any code whose ETag it does not know, so its updates stay.
        version = "0";
        vars = lib.listToAttrs (map toVar (lib.filter (lib.hasPrefix "@var ") header));
      };
    };

  # Negative as nixium needs it, and from the name, so that a new style does not move the others
  toId =
    directory:
    "-${toString (lib.fromHexString (lib.substring 0 7 (builtins.hashString "sha256" directory)))}";
in
{
  hjem.users.${user}.programs.nixium.helium.extensions.clngdbkpkpeebahjckkjfobafhncgmne.storage.indexedDB.stylish.styles =
    lib.listToAttrs (
      map (directory: lib.nameValuePair (toId directory) (toStyle directory)) (
        lib.subtractLists tooLarge (
          lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir styles))
        )
      )
    );
}
