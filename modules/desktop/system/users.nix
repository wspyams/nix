{ myvars, ... }:
{
  users.users.${myvars.identity.user} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];

    openssh.authorizedKeys.keys = [ ];
  };
}
