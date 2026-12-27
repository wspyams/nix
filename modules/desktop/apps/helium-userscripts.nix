{
  inputs,
  lib,
  myvars,
  ...
}:
let
  inherit (myvars.identity) user;

  scripts = {
    # One added in the browser gets the highest ID plus one, so count down from here for more.
    "9001" = "${inputs.cs-rin-enhanced}/cs-rin-ru-enhanced-mod.user.js";
    "9002" = "${inputs.cs-rin-enhanced-external}/CS-RIN-RU-ENHANCED-external.user.js";
    "9003" = inputs.cs-rin-hover-preview;
  };

  # By the URL in `@require`
  libraries."https://cs.rin.ru/forum/assets/javascript/jquery-3.7.1.min.js" = inputs.jquery;

  lists = [
    "connect"
    "exclude"
    "excludeMatch"
    "grant"
    "include"
    "match"
    "require"
  ];

  toCamelCase =
    name:
    let
      words = lib.splitString "-" name;
    in
    lib.head words + lib.concatMapStrings lib.toSentenceCase (lib.tail words);

  # What `parseMeta` of Violentmonkey makes of the header
  parseMeta =
    code:
    let
      header = lib.head (lib.splitString "==/UserScript==" code);
      fields = lib.groupBy (field: field.name) (
        lib.concatMap (
          line:
          let
            field = builtins.match "// @([^[:space:]]+)[[:space:]]*(.*)" (lib.trim line);
          in
          lib.optional (field != null) {
            name = toCamelCase (lib.head field);
            value = lib.last field;
          }
        ) (lib.splitString "\n" header)
      );
    in
    lib.genAttrs lists (_: [ ])
    // {
      resources = { };
    }
    // lib.mapAttrs (
      name: values:
      if lib.elem name lists then map (field: field.value) values else (lib.head values).value
    ) fields;

  toStored =
    id: file:
    let
      code = lib.readFile file;
    in
    {
      "scr:${id}" = {
        config = {
          enabled = 1;
          removed = 0;
          # The pins update them
          shouldUpdate = 0;
        };
        meta = parseMeta code;
        props = {
          id = lib.toInt id;
          position = lib.toInt id;
        };
      };
      "code:${id}" = code;
    };
in
{
  # Violentmonkey, by ID because only that has `storage`
  hjem.users.${user}.programs.nixium.helium.extensions.jinjaccalgkegednnccohejagnlnfdag.storage.local =
    lib.concatMapAttrs toStored scripts
    // lib.mapAttrs' (url: file: lib.nameValuePair "req:${url}" (lib.readFile file)) libraries;
}
