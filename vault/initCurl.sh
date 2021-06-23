#!/bin/bash

# setup vars
settingsDir="./settings"
url="http://127.0.0.1:8200/v1"
authority_username="test_authority"
authority_password="password"
authority_mnemonic="vehicle cycle cave thumb worry charge social flash mansion clerk film height"

# JWT keys
echo "creating new rsa256 key pair for JWT"
mkdir -p $settingsDir
openssl genrsa -out $settingsDir/jwt_privkey.pem 2048 2>/dev/null
openssl rsa -in $settingsDir/jwt_privkey.pem -outform PEM -pubout -out $settingsDir/jwt_pubkey.pem 2>/dev/null

# vault setup
echo "enabling avn-vault plugin"
curl -s \
    -H "X-Vault-Token: root" \
    -X POST \
    -d '{"type": "avn-vault"}' \
    $url/sys/mounts/avn-vault


echo "enabling vault approle auth method"
curl -s \
    -H "X-Vault-Token: root" \
    -X POST \
    -d '{"type": "approle"}' \
    $url/sys/auth/approle


echo "adding 'app' policy"
app_policy=$(jq -Rs '{ "policy": . }' ./policies/app.hcl)
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$app_policy" \
    $url/sys/policy/app


echo "creating 'avn-vault-app' approle"
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"policies": ["app"]}' \
    $url/auth/approle/role/avn-vault-app


echo "getting 'avn-vault-app' role_id"
role_id=$(curl -s \
    -H "X-Vault-Token: root" \
    -X GET \
    $url/auth/approle/role/avn-vault-app/role-id | jq -r '.data.role_id')


echo "getting 'avn-vault-app' secret_id"
secret_id=$(curl -s \
    -H "X-Vault-Token: root" \
    -X POST \
    -d '{}' \
    $url/auth/approle/role/avn-vault-app/secret-id | jq -r '.data.secret_id')


echo "enabling vault userpass auth method"
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"type": "userpass"}' \
    $url/sys/auth/userpass


echo "injecting user identity macro into 'authority' policy path"
userpass_accessor="$(curl -s -H "X-Vault-Token: root" $url/sys/auth | jq -r '.["userpass/"].accessor')"
cat > ./policies/authority.hcl << EOF
path "avn-vault/authority/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF


echo "adding 'authority' policy"
authority_policy=$(jq -Rs '{ "policy": . }' ./policies/authority.hcl)
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_policy" \
    $url/sys/policy/authority


echo "enabling vault jwt auth method"
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"type": "jwt"}' \
    $url/sys/auth/jwt


echo "uploading public key for JWT validation"
pubkey=$(cat $settingsDir/jwt_pubkey.pem)
jwt_pubkey_data=$(jq -n --arg p "$pubkey" '{"jwt_validation_pubkeys": $p}')
curl -s \
    -X PUT \
    -H "X-Vault-Token: root" \
    -d "${jwt_pubkey_data}" \
    $url/auth/jwt/config


echo "injecting jwt identity macro into 'user' policy path" 
jwt_accessor="$(curl -s -H "X-Vault-Token: root" $url/sys/auth | jq -r '.["jwt/"].accessor')"
cat > ./policies/user.hcl << EOF
path "avn-vault/user/{{identity.entity.aliases.${jwt_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF


echo "adding 'user' policy"
user_policy=$(jq -Rs '{ "policy": . }' ./policies/user.hcl)
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$user_policy" \
    $url/sys/policy/user


echo "creating new vault user: '$authority_username'"
authority_user_data=$(jq -n --arg t "userpass" --arg u $authority_username --arg p $authority_password --arg a "authority" '{"type": $t, "username": $u, "password": $p, "policies": $a}')
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_user_data" \
    $url/auth/userpass/users/$authority_username


echo "creating new avn-vault account for '$authority_username' from mnemonic"
authority_ecdsa_data=$(jq -n --arg n $authority_username --arg m "$authority_mnemonic" '{"name": $n, "mnemonic": $m}')
curl -s \
    -H "X-Vault-Token: root" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_ecdsa_data" \
    $url/avn-vault/authority/$authority_username > /dev/null


# config output
echo "writing json and yaml configs"
jq -n --arg u $url/ --arg r $role_id --arg s $secret_id --arg a $authority_username --arg p $authority_password '{"url": $u, "role_id": $r, "secret_id": $s, "authority_username": $a, "authority_password": $p}' > $settingsDir/config.json
yq eval -P $settingsDir/config.json > $settingsDir/config.yaml

echo "\e[31mYOU SHOULD REVOKE ROOT POWERS AFTER SETUP!\e[0m"
