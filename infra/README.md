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

The one that exists: [DNS on Cloudflare](cloudflare/dns/README.md).

A new service is a new folder with `main.tf` (provider), `<service>.tf` (resources), `run.sh` and a `README.md`. Its provider goes in the list in [`flake.nix`](flake.nix).

Running `run.sh` can change the live service. Credentials come from environment variables. State files, tokens and `.tfvars` stay out of git.
