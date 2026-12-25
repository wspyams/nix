# DNS on Cloudflare

A records for names that point at `cloud`, with its public address from [`vars/servers.nix`](../../../vars/servers.nix). There are none at the moment.

Records of the zone that are not listed here are never changed or deleted.

- [`main.tf`](main.tf): the provider.
- [`dns.tf`](dns.tf): the records. Another name for the server is one more word in `names`.
- [`run.sh`](run.sh): shows the changes and applies them after a `yes`.

It reads a Cloudflare API token from the variable `CLOUDFLARE_API_TOKEN`. The code reads the zone and its records, and creates or changes records, so the
token needs those rights for this one zone and no others.

A record that exists already is taken over: the first run after adding a name must say `1 to import, 0 to add` and `0 to destroy`.

- **Risk:** a wrong address takes that name down until it is corrected. Every other record is left alone.
- **Rollback:** correct `dns.tf` or the address and run it again.
