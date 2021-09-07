#!/bin/bash

if [ "$#" -eq 1 ]; then
    echo "Sourcing environment variables from $1"
    source $1
fi

function cleanup {
    echo "Exiting. Doing cleanup"
    unset UNSEAL_KEY
    unset VAULT_TOKEN
}

trap cleanup EXIT

set -e

# Initialise Vault
echo "* Invoking init-vault" "$@"
./init-vault.sh "$@"
echo "* Coming back frmo init-vault. Continuing"

config_output=$(readlink -f "$config_output")

if [[ -z "${gpg_key+x}" ]]; then
    echo "* Setting root & unseal tokens from init output"
    VAULT_TOKEN=$(cat ${config_output}/init.json | jq .root_token | tr -d '"')
    UNSEAL_KEY=$(cat ${config_output}/init.json | jq .keys | jq .[0])
    echo "*** Set VAULT_TOKEN" $VAULT_TOKEN
    echo "*** Set UNSEAL_KEY" $UNSEAL_KEY
else
    echo "* Encrypted input detected (GPG). Stoping. Decrypt keys from ${config_output}/init.json and set UNSEAL_KEY(s) and VAULT_TOKEN and trigger init-unseal.sh and init.sh scripts manually."
    exit
fi

export UNSEAL_KEY
echo "*** UNSEAL_KEY before invoking next step" ${UNSEAL_KEY:0:4}...${UNSEAL_KEY:60:64}
echo "* Invoking init-unseal" "$@"
./init-unseal.sh "$@"

export vault_root_token=$VAULT_TOKEN
echo "*** vault_root_token before invoking next step" ${vault_root_token:0:5}...
echo "* Invoking init" "$@"
./init.sh "$@"
