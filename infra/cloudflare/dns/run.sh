#!/usr/bin/env bash

set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
: "${CLOUDFLARE_API_TOKEN:?export it first}"

command -v tofu > /dev/null || exec nix develop ../.. -c ./run.sh "$@"

TF_VAR_server_address=$(nix eval --raw ../../..#nixosConfigurations.cloud.config.networking.staticAddress.address)
TF_VAR_home_address=$(nix eval --raw ../../..#nixosConfigurations.home.config.services.assistant.settings.ASSISTANT_HOST)
export TF_VAR_server_address TF_VAR_home_address

tofu init
tofu "${@:-apply}"
