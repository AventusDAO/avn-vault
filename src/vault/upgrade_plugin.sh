#!/bin/bash

if [ "$#" -eq 1 ]; then
    echo "Sourcing environment variables from $1"
    source $1
fi

function cleanup {
    unset vault_root_token
    echo -e "\e[31mError upgrading vault\e[0m"
}

trap cleanup EXIT
set -e

echo "* Registering upgraded avn-vault plugin"
SHA256=$(sha256sum ${upgraded_avn_vault_path} | cut -d ' ' -f1)

plugin_upgrade_data=$(jq -n --arg s $SHA256 p $upgraded_avn_vault_plugin_file_name '{"command": "$p", "sha256": $s}')
curl ${curl_args}\
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -X PUT \
    -d "$plugin_upgrade_data" \
    $vault_api_url/sys/plugins/catalog/secret/avn-vault

echo "* Reloading avn-vault plugin to use the new version"
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -X PUT \
    -d '{"plugin": "avn-vault"}' \
    $vault_api_url/sys/plugins/reload/backend

echo -e "\e[32mUpgrade complete!\e[0m"