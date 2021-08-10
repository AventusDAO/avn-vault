#!/bin/bash

if [ "$#" -eq 1 ]; then
    echo "Sourcing environment variables from $1"
    source $1
fi

function cleanup {
    unset UNSEAL_KEY
}

trap cleanup EXIT

# Check if vault is sealed
vault_sealed=$(curl -s ${vault_api_url}/sys/health | jq .sealed)
if [ "$vault_sealed" = false ] ; then
    echo -e "\e[33mVault is already unsealed. Skip step.\e[0m"
    exit
fi

if [ "$auto_unseal_migrate" = true ] ; then
    echo "Adding auto-unseal migration flag in the unseal request"
fi

echo "* Unsealing vault..."
vault_config=$(curl ${curl_args} --request POST --data '{"key": '${UNSEAL_KEY}', "migrate": '${auto_unseal_migrate:-false}'}' ${vault_api_url}/sys/unseal)

if [ "$print_sensitive_data_to_output" = true ] ; then
    echo -e "\e[33m------------\e[0m"
    echo ${vault_config} | jq
    echo -e "\e[33m------------\e[0m"
fi

