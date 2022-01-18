#!/bin/bash

function cleanup {
    rm -fr ${config_output}/curl_payload
}

trap cleanup EXIT

if [ "$#" -eq 1 ]; then
    echo "[init-vault] Sourcing environment variables from $1"
    source $1
fi

set -e

# Check if vault is initialized
initialized_vault=$(curl -s ${vault_api_url}/sys/health | jq .initialized)
if [ "$initialized_vault" = true ] ; then
    echo -e "[init-vault] \e[33mVault is already initialized. Skip step.\e[0m"
    exit
fi

if [ "$enable_auto_unseal" = true ] ; then
    echo "[init-vault] Initialising with auto-unseal enabled"
    shares_prefix="recovery"
    gpg_prefix="recovery_"
else
    echo "[init-vault] Initialising with Shamir seal"
    shares_prefix="secret"
    gpg_prefix=""
fi

# If GPG key is provided then encrypt keys root and unseal keys
if [ "$use_gpg_keys" = true ]; then
  echo "[init-vault] Found GPG key. Encrypting root and unseal keys with it"
# Build shares_gpg_keys from gpg_keys array
  printf -v intermediate_shares_gpg_keys '%s,' "${gpg_keys[@]}"
# Removes trailing comma that would make JSON invalid
  shares_gpg_keys=$(echo ${intermediate_shares_gpg_keys} | sed 's/,*$//g')

  init_gpg_encryption_params='"'${gpg_prefix}'pgp_keys":['${shares_gpg_keys}'],"root_token_pgp_key":"'${root_gpg_key}'",'
else
  echo "[init-vault] No GPG key found. No encryption will be applied to root and unseal keys."
fi

echo "[init-vault] Preparing to create output folder here: <" $config_output ">"
config_output=$(readlink -f "$config_output")
echo "[init-vault] Creating folder" ${config_output}
mkdir -p ${config_output}
echo "Output folder created"

echo '{
   '${init_gpg_encryption_params}'
   "'${shares_prefix}'_shares":'${total_shares:-1}',
   "'${shares_prefix}'_threshold":'${threshold_shares:-1}'
}' > ${config_output}/curl_payload

curl ${curl_args} --request POST --data @${config_output}/curl_payload ${vault_api_url}/sys/init > ${config_output}/init.json

if [ "$print_sensitive_data_to_output" = true ] ; then
    echo -e "[init-vault] \e[33m------------\e[0m"
    cat ${config_output}/init.json | jq
    echo -e "[init-vault] \e[33m------------\e[0m"
fi

echo Waiting for 10 seconds...
sleep 10

status=$(curl -s ${vault_api_url}/sys/health)
echo ${status}

vault_initialized=$(echo ${status} | jq .initialized)
echo Initialized Status at the End of Initting Vault: ${vault_initialized}

vault_unsealed=$(echo ${status} | jq .sealed)
echo Unsealed Status at the End of Initting Vault: ${vault_unsealed}
