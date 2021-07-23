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
# TODO -- Encrypt the values of unseal and root in the response.
# - https://www.vaultproject.io/api/system/init#pgp_keys
# - https://www.vaultproject.io/api/system/init#root_token_pgp_key

echo "* Sending initialising request to vault server"
curl -s --request POST --data '{"secret_shares": 1, "secret_threshold": 1}' ${vault_api_url}/sys/init > ${config_output}/init.json

if [ "$print_sensitive_data_to_output" = true ] ; then
    echo -e "\e[33m------------\e[0m"
    cat ${config_output}/init.json | jq
    echo -e "\e[33m------------\e[0m"
fi

# TODO Decrypt the GPG values
echo "* Setting root & unseal tokens from init output"
VAULT_TOKEN=$(cat ${config_output}/init.json | jq .root_token | tr -d '"')
UNSEAL_KEY=$(cat ${config_output}/init.json | jq .keys | jq .[0])

echo "* Unsealing vault..."
vault_config=$(curl -s --request POST --data '{"key": '${UNSEAL_KEY}'}' ${vault_api_url}/sys/unseal)

if [ "$print_sensitive_data_to_output" = true ] ; then
    echo -e "\e[33m------------\e[0m"
    echo ${vault_config} | jq
    echo -e "\e[33m------------\e[0m"
fi

export vault_root_token=$VAULT_TOKEN
sh ./init.sh
