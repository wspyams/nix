{ myvars, ... }:
{
  users.mutableUsers = false;
  users.users.root.hashedPassword = "!"; # locked
  users.users.${myvars.identity.user} = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    hashedPassword = "!";
  };
  security.sudo = {
    execWheelOnly = true;
    wheelNeedsPassword = false;
  };
}
