set shell := ["bash", "-euo", "pipefail", "-c"]

repo := justfile_directory()

# Build the installer ISOs
mod nixos-installer

alias iso := nixos-installer::iso

[private]
default:
    @just --justfile {{ justfile() }} --list --unsorted

# Rebuild this machine; extra arguments go to nixos-rebuild
[group('system')]
apply *args:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ -z "{{ args }}" ]] && command -v nh >/dev/null; then
        nh os switch {{ repo }}
    else
        sudo nixos-rebuild switch --flake "{{ repo }}#$(hostname)" {{ args }}
    fi

# Bump the pins, then rebuild
[group('system')]
upgrade: update apply

# Delete generations older than 30 days (the weekly nix.gc does this too)
[group('system')]
clean:
    sudo nix-collect-garbage --delete-older-than 30d

# Deploy cloud over the tailnet
[group('system')]
vps:
    nh os switch {{ repo }} -H cloud --target-host cloud --elevation-strategy=passwordless

# Copy cloud's Postgres and log opt-outs to ~/backups/firehose
[group('system')]
backup-vps:
    #!/usr/bin/env bash
    set -euo pipefail
    umask 077
    mkdir -p ~/backups/firehose
    out=~/backups/firehose/$(date +%F-%H%M%S)
    ssh -n cloud 'sudo -u postgres pg_dump -Fc bot' | cat > "$out-bot.dump"
    ssh cloud sudo bash -s <<'END' | cat > "$out-logs-optout.tsv"
    CLICKHOUSE_PASSWORD=$(< /run/agenix/clickhouse-password) clickhouse-client --host 127.0.0.1 --user rustlog \
        --query 'SELECT * FROM firehose.logs_optout FORMAT TSVWithNamesAndTypes' < /dev/null
    END
    ls -lh "$out"*

# Bump all pins, or only the named ones (`tack undo` rolls back)
[group('pins')]
update *pins:
    cd {{ repo }} && GITHUB_TOKEN=$(gh auth token) tack update {{ pins }}

# Show which pins are behind
[group('pins')]
outdated:
    cd {{ repo }} && tack look

# Run the pre-commit hooks on every file, evaluate every host, validate the desktop config and build the sandboxed apps
[group('checks')]
check:
    cd {{ repo }} && nix build --no-link .#checks.x86_64-linux.pre-commit
    cd {{ repo }} && nix flake check --no-build
    cd {{ repo }} && nix flake check --no-build ./nixos-installer
    cd {{ repo }} && nix build --no-link .#checks.x86_64-linux.niri-config .#checks.x86_64-linux.noctalia-config .#checks.x86_64-linux.nixpaks

# Format every Nix file
[group('checks')]
fmt:
    cd {{ repo }} && git ls-files -z '*.nix' | xargs -0 nix fmt --

# Install the git hooks in this clone (entering `nix develop` does it too)
[group('checks')]
hooks:
    cd {{ repo }} && nix develop -c true
