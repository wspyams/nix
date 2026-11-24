{ inputs, ... }:
{
  imports = [ inputs.agenix.nixosModules.default ];

  age.identityPaths = [
    "/etc/agenix/key.txt"
    "/etc/ssh/ssh_host_ed25519_key"
  ];
}
