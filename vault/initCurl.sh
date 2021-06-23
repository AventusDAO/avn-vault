#!/bin/bash

settingsDir="./settings"
url="http://127.0.0.1:8200/v1/"
authority_username="test_authority"
authority_password="password"
authority_mnemonic="vehicle cycle cave thumb worry charge social flash mansion clerk film height"

# Login to vault
export VAULT_ADDR='http://127.0.0.1:8200'
vault login root

curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"type": "avn-vault"}' \
    http://127.0.0.1:8200/v1/sys/mounts/avn-vault

curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"type": "approle"}' \
    http://127.0.0.1:8200/v1/sys/auth/approle

app_policy=$(jq -Rs '{ "policy": . }' ./policies/app.hcl)
curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data "$app_policy" \
    http://127.0.0.1:8200/v1/sys/policy/app

curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data '{"policies": ["app"]}' \
    http://127.0.0.1:8200/v1/auth/approle/role/avn-vault-app

role_id=$(curl \
    -H "X-Vault-Token: root" \
    -X GET \
    http://127.0.0.1:8200/v1/auth/approle/role/avn-vault-app/role-id | jq -r '.data.role_id')

secret_id=$(curl \
    -H "X-Vault-Token: root" \
    -X POST \
    --data '{}' \
    http://127.0.0.1:8200/v1/auth/approle/role/avn-vault-app/secret-id | jq -r '.data.secret_id')

curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data '{"type": "userpass"}' \
    http://127.0.0.1:8200/v1/sys/auth/userpass

userpass_accessor="$(curl --header "X-Vault-Token: root" http://127.0.0.1:8200/v1/sys/auth | jq -r '.["userpass/"].accessor')"
cat > ./policies/authority.hcl << EOF
path "avn-vault/authority/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

authority_policy=$(jq -Rs '{ "policy": . }' ./policies/authority.hcl)
curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data "$authority_policy" \
    http://127.0.0.1:8200/v1/sys/policy/authority

curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data '{"type": "jwt"}' \
    http://127.0.0.1:8200/v1/sys/auth/jwt

mkdir -p $settingsDir
openssl genrsa -out $settingsDir/jwt_privkey.pem 2048
openssl rsa -in $settingsDir/jwt_privkey.pem -outform PEM -pubout -out $settingsDir/jwt_pubkey.pem

vault write auth/jwt/config jwt_validation_pubkeys=@$settingsDir/jwt_pubkey.pem

jwt_accessor="$(curl --header "X-Vault-Token: root" http://127.0.0.1:8200/v1/sys/auth | jq -r '.["jwt/"].accessor')"
cat > ./policies/user.hcl << EOF
path "avn-vault/user/{{identity.entity.aliases.${jwt_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

user_policy=$(jq -Rs '{ "policy": . }' ./policies/user.hcl)
curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data "$user_policy" \
    http://127.0.0.1:8200/v1/sys/policy/user

curl \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data '{"type": "userpass", "username": "${authority_username}", "password": "password", "policies": "authority"}' \
    http://127.0.0.1:8200/v1/auth/userpass/users/$authority_username

curl -s \
    --header "X-Vault-Token: root" \
    --header "Content-type: application/json" \
    --request POST \
    --data '{"name": "${authority_username}", "mnemonic": "vehicle cycle cave thumb worry charge social flash mansion clerk film height"}' \
    http://127.0.0.1:8200/v1/avn-vault/authority/$authority_username > /dev/null

jq -n --arg u $url --arg r $role_id --arg s $secret_id --arg a $authority_username --arg p $authority_password '{"url": $u, "role_id": $r, "secret_id": $s, "authority_username": $a, "authority_password": $p}' > $settingsDir/config.json
yq eval -P $settingsDir/config.json > $settingsDir/config.yaml

## we should revoke root powers after setup
