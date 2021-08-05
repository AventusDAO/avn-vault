#!/bin/bash

if [ "$#" -eq 1 ]; then
    echo "Sourcing environment variables from $1"
    source $1
fi

function cleanup {
    unset UNSEAL_KEY
    unset VAULT_TOKEN
}

trap cleanup EXIT

set -e

# Initialise Vault
./init-vault.sh "$@"

config_output=$(readlink -f "$config_output")

if [[ -z "${gpg_key+x}" ]]; then
    echo "* Setting root & unseal tokens from init output"
    VAULT_TOKEN=$(cat ${config_output}/init.json | jq .root_token | tr -d '"')
    UNSEAL_KEY=$(cat ${config_output}/init.json | jq .keys | jq .[0])
else
    echo "* Encrypted input detected (GPG). Stoping. Decrypt keys from ${config_output}/init.json and set UNSEAL_KEY(s) and VAULT_TOKEN and trigger init-unseal.sh and init.sh scripts manually."
    exit
fi

export UNSEAL_KEY
./init-unseal.sh "$@"

export vault_root_token=$VAULT_TOKEN
./init.sh "$@"
