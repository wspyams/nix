final: prev: {
  chatterino7 = prev.chatterino7.overrideAttrs (_: {
    __intentionallyOverridingVersion = true;
    version = "unstable-2026-12-13";
    src = final.fetchFromGitHub {
      owner = "SevenTV";
      repo = "chatterino7";
      rev = "e4c3787f232e020e1dd26f5751da9f7c4c0070c2";
      hash = "sha256-yH5OypIBEz07Ts+VNiebP37tMFBYyrq4iVxZQgRKuqE=";
      fetchSubmodules = true;
      leaveDotGit = true;
      postFetch = ''
        git -C $out rev-parse --short HEAD > $out/GIT_HASH
        find "$out" -name .git -print0 | xargs -0 rm -rf
      '';
    };
    passthru.updateScript = final.nix-update-script {
      extraArgs = [ "--version=branch" ];
    };
  });
}
