#!/bin/bash

curl --request POST --data '{"secret_shares": 1, "secret_threshold": 1}' $1/v1/sys/init > init.json

VAULT_TOKEN=$(cat init.json | jq .root_token | tr -d '"')
UNSEAL_KEY=$(cat init.json | jq .keys | jq .[0])
rm init.json

echo "unsealing vault..."
curl --request POST --data '{"key": '${UNSEAL_KEY}'}' $1/v1/sys/unseal

echo "ROOT_TOKEN: $VAULT_TOKEN"

sh ./init.sh $1 $2 $VAULT_TOKEN