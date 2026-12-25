---
name: new-host
description: Add a machine to this flake - a server, an agent machine, a desktop or a remote builder - or wire an existing one into outputs/, hosts/, vars/ and the secrets. Use before writing any file of a new host.
---

# Add a host

You write the configuration and prove that it evaluates and builds. **Partitioning, installing, keys, `agenix` and activation are the user's**: give the commands.

## 1. Ask what cannot be guessed

The name, the role, the disk device as the machine names it, how it gets its address, and who can reach its console if SSH fails. A wrong interface, address
or disk makes the machine unreachable or erases the wrong one.

| Role          | Import                                                              | Closest example                         |
| ------------- | ------------------------------------------------------------------- | --------------------------------------- |
| Server        | `modules/server` (brings `modules/base`)                            | `outputs/x86_64-linux/cloud.nix`     |
| Agent machine | `modules/agent.nix` (a server that also runs coding agents)         | the same, with this import instead      |
| Desktop       | `modules/base` and `modules/desktop`                                | `outputs/x86_64-linux/home.nix`        |

Read the role before you use it. `modules/server` is written for a QEMU guest, and `modules/desktop` brings one user's whole desktop with its secrets.
Everything in a role folder is imported by itself, for every host of that role: what only one machine needs goes in `hosts/<name>/`.

## 2. Files

1. `outputs/x86_64-linux/<name>.nix`, which is found by itself:

   ```nix
   { config, inputs, ... }:
   {
     flake.nixosConfigurations.<name> = config.mylib.nixosSystem {
       modules = [
         inputs.disko.nixosModules.disko
         ../../modules/server
         ../../hosts/<name>
       ];
     };
   }
   ```

2. `hosts/<name>/default.nix`: imports the files next to it and sets `networking.hostName` (the name of the configuration), the boot loader, the login keys and
   `system.stateVersion`: the release it is installed with, never changed later.
3. `hosts/<name>/disko.nix`: the disks. Hardware settings come from `nixos-generate-config --show-hardware-config` on the machine itself, never from another
   host.
4. The network. A server role opens no port: the host has to open SSH on `tailscale0`, as `hosts/cloud/networking.nix` does. A new machine is not on the
   tailnet yet, so its installer opens the public interface until the first deploy (`nixos-installer/cloud.nix`). Without that nobody gets in.
5. `vars/servers.nix`: addresses and public keys that more than one file needs, as options with a description. The values go in `private.nix` of
   `nix-secrets`. At least two login keys, so that losing one locks
   nobody out. The desktop's SSH aliases are in `modules/desktop/networking/ssh.nix`.
6. CI names its hosts: add the new one in `.github/workflows/ci.yml` and in the weekly pin update.
7. The machine in `AGENTS.md` and `README.md`.

`git add` all of it, or Nix does not see it.

## 3. Secrets

A host decrypts nothing until its public key is a recipient. In `~/nix-secrets`: the key as `keys/<name>.pub`, and that name in the rules of
`agenix-rules.nix`, only for the secrets this machine needs. Then the user runs `agenix -r`, pushes, and `just update secrets`. The key exists only after the
installation, so the first boot has no secrets: SSH must work without them. More in the skill `secrets`.

## 4. Check

```sh
nix eval --raw .#nixosConfigurations.<name>.config.system.build.toplevel.drvPath
nix build --no-link .#nixosConfigurations.<name>.config.system.build.toplevel
nix eval --json .#nixosConfigurations.<name>.config.networking.firewall.interfaces
just check
```

The derivations of the existing hosts must be the same as before.

## 5. Install

The user does this. `nixos-installer/cloud.nix` shows the whole way for a server: the ISO, the check of the disk and the interface before anything is erased,
the new keys, and the order of the steps after it. Before giving a command that erases a disk, let the user name the device from `lsblk` on that machine.
Later deploys go like those of `cloud`: a confirmation each time, and a new connection tried before the old session is closed.

## Example: a remote builder

A machine that builds for `cloud`. Both ends need something.

**On the builder**, a server with `nix.sshServe` from nixpkgs, which makes the account `nix-ssh` that can do nothing but talk to the Nix daemon:

```nix
nix.sshServe = {
  enable = true;
  protocol = "ssh-ng";
  keys = [ "ssh-ed25519 AAAA... builder key of cloud" ];
};
nix.settings = {
  allowed-users = [ "nix-ssh" ];
  experimental-features = [ "auto-allocate-uids" "cgroups" ];
  auto-allocate-uids = true;
  use-cgroups = true;
};
services.openssh.settings.AllowUsers = [ "nix-ssh" ];
```

- Leave `trusted` off. It is **as good as root on the builder**, and `cloud` is reachable from the internet. Without it the builder refuses paths that are not
  signed, so what `cloud` built itself cannot be an input. That an untrusted account is enough for the rest follows from Lix's source; nobody has tried it yet.
- The server role lets only the login user in over SSH and to the daemon, which is why both lists get the second name. The lists are merged.

**On `cloud`**, in `hosts/cloud/`, the options of `modules/base/remote-builders.nix`:

```nix
modules.remote-builders = {
  enable = true;
  hostName = "<name or address>";
  publicHostKey = "ssh-ed25519 AAAA...";
  sshUser = "nix-ssh";
  sshKey = "/run/agenix/remote-builder-key";
  maxJobs = 4;
};
```

The private key is a new secret of `cloud`, without a passphrase and used for nothing else. `cloud` runs what the builder returns: only a machine the user
controls can be one.

After the user activated both, the first command has to reach the builder's store, and the second one has to say that it builds on `ssh-ng://`:

```sh
sudo nix store ping --store 'ssh-ng://nix-ssh@<name>?ssh-key=/run/agenix/remote-builder-key'
nix build --no-link --max-jobs 0 --impure --expr '(builtins.getFlake "nixpkgs").legacyPackages.x86_64-linux.runCommand "remote-${toString builtins.currentTime}" { } "echo ok > $out"'
```

They are the user's to run. To undo it, set `enable = false`: builds are local again.
