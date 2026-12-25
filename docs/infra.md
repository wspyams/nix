# Infrastructure as code

What exists outside NixOS, as [OpenTofu](https://opentofu.org) code. One folder per provider, and in it one per service, each with its own state.

```
infra/
├── flake.nix          OpenTofu with the providers, from the main flake's nixpkgs
└── cloudflare/
    └── dns/           api.yamil.sh, firehose.yamil.sh
```

```sh
cd infra/cloudflare/dns
./run.sh
```

A new service is a new folder with `main.tf` (provider), `<service>.tf` (resources), `run.sh` and a section here. Its provider goes in the list in [`flake.nix`](../infra/flake.nix).

Running `run.sh` can change the live service. Credentials come from environment variables. State files, tokens and `.tfvars` stay out of git.

## DNS on Cloudflare

Managed here: the A records of `api.yamil.sh` and `firehose.yamil.sh`, with the public address of `cloud` from [`vars/servers.nix`](../vars/servers.nix).

Not managed here: every other record of the zone. They are never changed or deleted.

- [`main.tf`](../infra/cloudflare/dns/main.tf): the provider.
- [`dns.tf`](../infra/cloudflare/dns/dns.tf): the records. Another name for the server is one more word in `names`.
- [`run.sh`](../infra/cloudflare/dns/run.sh): shows the changes and applies them after a `yes`.

It reads a Cloudflare API token from the variable `CLOUDFLARE_API_TOKEN`. The code reads the zone and its records, and creates or changes records, so the
token needs those rights for this one zone and no others.

A record that exists already is taken over. The first run must say `2 to import, 0 to add` and `0 to destroy`.

- **Risk:** a wrong address takes both down until it is corrected. Every other record is left alone.
- **Rollback:** correct `dns.tf` or the address and run it again.
