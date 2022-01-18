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
echo "* Coming back from init-vault. Continuing"
echo Use GPG keys: $use_gpg_keys

config_output=$(readlink -f "$config_output")


if [ "$use_gpg_keys" = false ]; then
    echo "* Setting root & unseal tokens from init output"
    VAULT_TOKEN=$(cat ${config_output}/init.json | jq .root_token | tr -d '"')
    UNSEAL_KEYS_JSON=$(cat ${config_output}/init.json | jq .keys)
    NUMBER_KEYS=$(echo ${UNSEAL_KEYS_JSON} | jq length)

    UNSEAL_KEYS=()
    for ((i=0;i<${NUMBER_KEYS};i++))
    do
        UNSEAL_KEY=$(echo ${UNSEAL_KEYS_JSON} | jq .[${i}])
        UNSEAL_KEYS+=(${UNSEAL_KEY})

        export UNSEAL_KEY
        echo "* Invoking init-unseal with env file [$@] and key ${UNSEAL_KEY:0:4}...${UNSEAL_KEY:60:64}"
        ./init-unseal.sh "$@"
    done

else
    echo "* Encrypted input detected (GPG). Stopping. Decrypt keys from ${config_output}/init.json and set UNSEAL_KEY(s) and VAULT_TOKEN and trigger init-unseal.sh and init.sh scripts manually."
    exit
fi


export vault_root_token=$VAULT_TOKEN
echo "*** vault_root_token before invoking next step" ${vault_root_token:0:5}...
echo "* Invoking init" "$@"
./init.sh "$@"
echo 'End of Init-Prod'