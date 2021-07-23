#!/bin/bash

if [ "$#" -eq 1 ]; then
    echo "Sourcing environment variables from $1"
    source $1
fi

function cleanup {
    unset UNSEAL_KEY
}

trap cleanup EXIT

echo "* Unsealing vault..."
vault_config=$(curl ${curl_args} --request POST --data '{"key": '${UNSEAL_KEY}'}' ${vault_api_url}/sys/unseal)

if [ "$print_sensitive_data_to_output" = true ] ; then
    echo -e "\e[33m------------\e[0m"
    echo ${vault_config} | jq
    echo -e "\e[33m------------\e[0m"
fi

