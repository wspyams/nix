{
  inputs,
  lib,
  myvars,
  pkgs,
  ...
}:
let
  inherit (myvars.identity) user repo;

  skills = lib.attrNames (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../../../agents/skills)
  );
in
{
  hjem.users.${user}.packages = [ pkgs.ctx7 ];
  environment.sessionVariables.CTX7_TELEMETRY_DISABLED = "1";

  systemd.user.tmpfiles.users.${user}.rules = [
    "L %h/.claude/CLAUDE.md - - - - ${repo}/agents/global-rules.md"
    "L %h/.config/opencode/AGENTS.md - - - - ${repo}/agents/global-rules.md"
    "L+ %h/.claude/skills/nixos - - - - ${inputs.nixos-ai-skill}"
  ]
  ++ map (name: "L %h/.claude/skills/${name} - - - - ${repo}/agents/skills/${name}") skills;
}
