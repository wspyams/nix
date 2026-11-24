{ myvars, ... }:
{
  programs.nh = {
    enable = true;
    flake = myvars.identity.repo;
  };
}
