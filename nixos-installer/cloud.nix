{
  self,
  config,
  inputs,
  ...
}:
let
  server = config.servers.cloud;
in
{
  flake.nixosConfigurations.cloud-installer = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
      "${inputs.nixpkgs}/nixos/modules/profiles/qemu-guest.nix"
      ../hosts/cloud/static-address.nix
      (
        { pkgs, lib, ... }@nixos:
        let
          # Reachable on the public address until the first deploy: a new machine is not on the tailnet.
          target =
            (self.nixosConfigurations.cloud.extendModules {
              modules = [ { networking.firewall.interfaces.${interface}.allowedTCPPorts = [ 22 ]; } ];
            }).config;
          hostKey =
            (lib.findFirst (
              k: k.type == "ed25519"
            ) (throw "cloud has no ed25519 host key") target.services.openssh.hostKeys).path;
          interface = "ens18";
          targetAddresses = lib.concatMap (unit: map (a: lib.head (lib.splitString "/" a)) unit.address) (
            lib.filter (unit: unit.matchConfig.Name or null == interface) (
              lib.attrValues target.systemd.network.networks
            )
          );
          networkHelp = pkgs.writeText "cloud-network-help" ''

            The installed system would be unreachable: it takes public SSH only on ${interface}, with the
            address it was built with. Nothing was erased. Change the configuration on the desktop:

            - The interface has another name: replace ${interface} in hosts/cloud/networking.nix and
              nixos-installer/cloud.nix.
            - No address: set networking.staticAddress in hosts/cloud/networking.nix, from publicAddress
              and publicGateway in private.nix of nix-secrets.

            Then build a new ISO: this one installs the system it was built with. To install all the
            same, run: install-cloud --skip-network-check
          '';
          nextSteps = pkgs.writeText "cloud-next-steps" ''

            Run `poweroff`. When the VM is off, remove the ISO and start it.
            Everything below runs on the desktop, in `bash`, from ~/nixos.

            1. Encrypt the secrets to the new age key:
                 echo '<age key>' > ~/nix-secrets/keys/firehose.pub
                 agenix -r
                 git -C ~/nix-secrets commit -am 'new firehose key' && git -C ~/nix-secrets push
                 just update secrets
            2. Put the SSH host key in ~/nix-secrets/private.nix (hostKey), push it, `just update secrets`, then activate the desktop:
                 just apply
               This machine has the address ${server.publicAddress}. If the old one had another, change also:
               the DNS records of the bot's domains, and the far end of the tunnel, which its operator has to change. Until then
               the bot's sites are down and the check in step 8 fails.
            3. Forget the old host key. The login must work without a question:
                 for h in cloud cloud-public ${server.publicAddress} ${server.tailnetAddress}; do ssh-keygen -R "$h"; done
                 ssh cloud-public hostname
               The secret bot/firehose-uplink-known-hosts.age may hold the old host key too. If the
               firehose uplink is in use, update it with `agenix -e bot/firehose-uplink-known-hosts.age`.
            4. Join the tailnet: open the link it prints, or send it to the Headscale operator.
                 ssh cloud-public sudo tailscale up --login-server=${config.private.headscale}
                 ssh cloud-public tailscale ip -4
               If that is not ${server.tailnetAddress}, correct it in private.nix the same way.
               This must work before you go on, because step 6 closes SSH on the public address:
                 ssh cloud hostname
            5. Restore Postgres, BEFORE the deploy: until then the database is empty, and without
               secrets nothing can write to it.
                 dump=$(ls ~/backups/firehose/*-bot.dump | tail -n 1); echo "$dump"
                 ssh cloud 'cd / && sudo -u postgres pg_restore --exit-on-error --single-transaction -d bot' < "$dump"
            6. Deploy:
                 just vps
                 ssh cloud systemctl --failed
            7. Restore the opt-out list, BEFORE step 9. Chat of people on it is recorded all the same: the
               list hides them on the logs site, which without it shows everyone.
                 optouts=$(ls ~/backups/firehose/*-logs-optout.tsv | tail -n 1); echo "$optouts"
                 ch() { ssh cloud "sudo sh -c 'CLICKHOUSE_PASSWORD=\$(cat /run/agenix/clickhouse-password) clickhouse-client --host 127.0.0.1 --user rustlog --query \"$1\"'"; }
                 ch 'INSERT INTO firehose.logs_optout FORMAT TSVWithNamesAndTypes' < "$optouts"
               These two numbers must be the same:
                 ch 'SELECT uniqExact(kind, id) FROM firehose.logs_optout' < /dev/null
                 tail -n +3 "$optouts" | cut -f 1,2 | sort -u | wc -l
            8. Check the tunnel. This must print ${lib.head server.routedAddresses}; if not, stop here. The shards connect
               to Twitch from such addresses, and failed attempts only earn a cool-down:
                 ssh cloud curl -s -m 8 --interface ${lib.head server.routedAddresses} https://api.ipify.org; echo
            9. Only now record chat again. The second command must print "active" four times:
                 ssh cloud 'sudo touch /var/lib/bot-firehose-armed && sudo systemctl restart bot-firehose-boot bot-firehose-edge'
                 ssh cloud systemctl is-active bot-firehose-{0,1,2,3}a
          '';
          installBotVps = pkgs.writeShellApplication {
            name = "install-cloud";
            runtimeInputs = [
              pkgs.util-linux
              pkgs.coreutils
              pkgs.gnused
              pkgs.iproute2
              pkgs.openssh
              target.age.package
            ];
            text = ''
              case "''${1:-}" in
                "") network_check=1 ;;
                --skip-network-check) network_check= ;;
                *) echo "usage: install-cloud [--skip-network-check]" >&2; exit 2 ;;
              esac
              disk=${target.disko.devices.disk.main.device}
              if [ "$(id -u)" -ne 0 ]; then echo "run as root" >&2; exit 1; fi
              if [ ! -b "$disk" ]; then
                echo "$disk does not exist. Disks here:" >&2
                lsblk -d -o NAME,SIZE,MODEL >&2
                echo "Change it in hosts/cloud/disko.nix and rebuild the ISO." >&2
                exit 1
              fi
              expected="${toString targetAddresses}"
              in_use=$(ip -4 -o addr show dev ${interface} scope global 2>/dev/null |
                sed -n 's|.* inet \([0-9.]*\).*|\1|p' | paste -sd ' ' || true)
              problem=
              if [ ! -e /sys/class/net/${interface} ]; then
                problem="there is no interface ${interface} here."
              elif [ -z "$expected" ] && [ -z "$(ip -4 -o addr show dev ${interface} scope global dynamic)" ]; then
                problem="the installed system has no address for ${interface}, and no DHCP server gave one."
              fi
              if [ -n "$problem" ] && [ -n "$network_check" ]; then
                echo "REFUSED: $problem Interfaces here:" >&2
                ip -br addr >&2
                cat ${networkHelp} >&2
                exit 1
              fi
              if [ -n "$expected" ] && [ "$in_use" != "$expected" ]; then
                echo "WARNING: the installed system will only have the address $expected, but ${interface} has: ''${in_use:-none}." >&2
                echo "If $expected is wrong for this network, stop: it would be unreachable. Correct private.nix in nix-secrets and build a new ISO." >&2
                echo
              fi
              lsblk "$disk"
              echo
              echo "This ERASES $disk and installs cloud."
              ${target.system.build.destroyFormatMount}/bin/disko-destroy-format-mount

              echo
              echo "agenix is about to report that it cannot decrypt the secrets. That is expected:"
              echo "they are not encrypted to this machine's new key yet."
              nixos-install --root /mnt --system ${target.system.build.toplevel} \
                --no-root-passwd --no-channel-copy

              host_key=/mnt${hostKey}
              install -d -m 0755 "$(dirname "$host_key")"
              ssh-keygen -q -t ed25519 -N "" -C root@${target.networking.hostName} -f "$host_key"

              age_key=/mnt${toString target.age.key.path}
              if [ ! -s "$age_key" ]; then
                echo "FAILED: the activation did not create $age_key. Look for the first error above." >&2
                exit 1
              fi
              age_public=$(age-keygen -y "$age_key")
              sync

              echo
              echo "Installed. The PUBLIC halves of the new machine's keys. Copy both now."
              echo
              echo "SSH host key:"
              cut -d ' ' -f 1,2 "$host_key.pub"
              echo
              echo "age key (also in ${toString target.age.key.publicKeyPath} on the new machine):"
              echo "$age_public"
              cat ${nextSteps}
            '';
          };
        in
        {
          isoImage.contents = [
            {
              source = self.outPath;
              target = "/nixos-config";
            }
          ];
          image.baseName = lib.mkForce "cloud-installer";

          networking.hostName = "cloud-installer";
          networking.networkmanager.enable = lib.mkForce false;
          networking.useNetworkd = true;
          networking.staticAddress = {
            enable = true;
            inherit interface;
            address = server.publicAddress;
            gateway = server.publicGateway;
          };

          boot.zfs.forceImportRoot = false;
          system.stateVersion = "26.05";

          nix.settings.experimental-features = [
            "nix-command"
            "flakes"
            "pipe-operators" # the ISO has CppNix; Lix says pipe-operator
          ];

          services.qemuGuest.enable = true;

          services.openssh = {
            enable = true;
            openFirewall = true;
            settings = {
              PasswordAuthentication = false;
              KbdInteractiveAuthentication = false;
              PermitRootLogin = "prohibit-password";
              KexAlgorithms = [
                "mlkem768x25519-sha256"
                "mlkem768nistp256-sha256"
                "sntrup761x25519-sha512"
                "sntrup761x25519-sha512@openssh.com"
              ];
            };
          };
          users.users.root.openssh.authorizedKeys.keys = server.loginKeys;

          environment.systemPackages = [
            pkgs.git
            pkgs.disko
            installBotVps
          ];

          services.getty.autologinUser = lib.mkForce "root";
          users.motd = ''

            ▷ bot VPS installer

            SSH in with either cloud login key, as root. Host key fingerprint:
              ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
            Addresses: ip -br addr
            Install: install-cloud
            The flake lives at /iso/nixos-config.
          '';
        }
      )
    ];
  };
}
