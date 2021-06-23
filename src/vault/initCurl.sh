#!/bin/bash

settingsDir="./settings"
url="http://127.0.0.1:8200/v1"
authority_username="test_authority"
authority_password="password"
authority_mnemonic="vehicle cycle cave thumb worry charge social flash mansion clerk film height"

curl \
    -H "X-Vault-Token: root" \
    -X POST \
    -d '{"type": "avn-vault"}' \
    $url/sys/mounts/avn-vault

curl \
    -H "X-Vault-Token: root" \
    -X POST \
    -d '{"type": "approle"}' \
    $url/sys/auth/approle

app_policy=$(jq -Rs '{ "policy": . }' ./policies/app.hcl)
curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$app_policy" \
    $url/sys/policy/app

curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"policies": ["app"]}' \
    $url/auth/approle/role/avn-vault-app

role_id=$(curl \
    -H "X-Vault-Token: root" \
    -X GET \
    $url/auth/approle/role/avn-vault-app/role-id | jq -r '.data.role_id')

secret_id=$(curl \
    -H "X-Vault-Token: root" \
    -X POST \
    -d '{}' \
    $url/auth/approle/role/avn-vault-app/secret-id | jq -r '.data.secret_id')

curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"type": "userpass"}' \
    $url/sys/auth/userpass

userpass_accessor="$(curl -H "X-Vault-Token: root" $url/sys/auth | jq -r '.["userpass/"].accessor')"
cat > ./policies/authority.hcl << EOF
path "avn-vault/authority/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

authority_policy=$(jq -Rs '{ "policy": . }' ./policies/authority.hcl)
curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_policy" \
    $url/sys/policy/authority

curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"type": "jwt"}' \
    $url/sys/auth/jwt

mkdir -p $settingsDir
openssl genrsa -out $settingsDir/jwt_privkey.pem 2048
openssl rsa -in $settingsDir/jwt_privkey.pem -outform PEM -pubout -out $settingsDir/jwt_pubkey.pem

pubkey=$(cat $settingsDir/jwt_pubkey.pem)
jwt_pubkey=$( jq -n --arg p "$pubkey" '{"jwt_validation_pubkeys": $p}' )
curl \
    -X PUT \
    -H "X-Vault-Token: root" \
    -d "${jwt_pubkey}" \
    $url/auth/jwt/config

jwt_accessor="$(curl -H "X-Vault-Token: root" $url/sys/auth | jq -r '.["jwt/"].accessor')"
cat > ./policies/user.hcl << EOF
path "avn-vault/user/{{identity.entity.aliases.${jwt_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

user_policy=$(jq -Rs '{ "policy": . }' ./policies/user.hcl)
curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$user_policy" \
    $url/sys/policy/user

authority_user_data=$(jq -n --arg t "userpass" --arg u $authority_username --arg p $authority_password --arg a "authority" '{"type": $t, "username": $u, "password": $p, "policies": $a}')
curl \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_user_data" \
    $url/auth/userpass/users/$authority_username

authority_user_data=$(jq -n --arg n $authority_username --arg m $authority_mnemonic '{"name": $n, "mnemonic": $m}')
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"name": "${authority_username}", "mnemonic": "vehicle cycle cave thumb worry charge social flash mansion clerk film height"}' \
    $url/avn-vault/authority/$authority_username > /dev/null

jq -n --arg u $url/ --arg r $role_id --arg s $secret_id --arg a $authority_username --arg p $authority_password '{"url": $u, "role_id": $r, "secret_id": $s, "authority_username": $a, "authority_password": $p}' > $settingsDir/config.json
yq eval -P $settingsDir/config.json > $settingsDir/config.yaml

## we should revoke root powers after setup
