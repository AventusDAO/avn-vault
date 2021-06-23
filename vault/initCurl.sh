#!/bin/bash

settingsDir="./settings"
url="http://127.0.0.1:8200/v1/"
authority_username="test_authority"
authority_password="1234567"
authority_mnemonic="vehicle cycle cave thumb worry charge social flash mansion clerk film height"

# Login to vault
export VAULT_ADDR='http://127.0.0.1:8200'
vault login root


# App config
# vault secrets enable -path=avn-vault avn-vault

curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"type": "avn-vault"}' \
    http://127.0.0.1:8200/v1/sys/mounts/avn-vault

# vault auth enable approle
curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"type": "approle"}' \
    http://127.0.0.1:8200/v1/sys/auth/approle


# vault policy write app ./policies/app.hcl
app_policy=$(jq -Rs '{ "policy": . }' ./policies/app.hcl)
curl \
    --header "X-Vault-Token: root" \
    --request PUT \
    --data "$app_policy" \
    http://127.0.0.1:8200/v1/sys/policy/app


# vault write auth/approle/role/avn-vault-app token_policies="app"
curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"policies": ["app"]}' \
    http://127.0.0.1:8200/v1/auth/approle/role/avn-vault-app

# role_id=$(vault read auth/approle/role/avn-vault-app/role-id -format=json | jq -r '.data.role_id')
role_id=$(curl \
    -H "X-Vault-Token: root" \
    -X GET \
    http://127.0.0.1:8200/v1/auth/approle/role/avn-vault-app/role-id | jq -r '.data.role_id')

# secret_id=$(vault write -f auth/approle/role/avn-vault-app/secret-id -format=json | jq -r '.data.secret_id')
secret_id=$(curl \
    -H "X-Vault-Token: root" \
    -X POST \
    --data '{}' \
    http://127.0.0.1:8200/v1/auth/approle/role/avn-vault-app/secret-id | jq -r '.data.secret_id')


# Authority config
# vault auth enable userpass
curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"type": "userpass"}' \
    http://127.0.0.1:8200/v1/sys/auth/userpass

# userpass_accessor="$(vault auth list | awk '/^userpass/ {print $3}')"
userpass_accessor="$(curl --header "X-Vault-Token: ..." http://127.0.0.1:8200/v1/sys/auth | awk '/^userpass/ {print $3}')"
cat > ./policies/authority.hcl << EOF
path "avn-vault/authority/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

# vault policy write authority ./policies/authority.hcl
authority_policy=$(jq -Rs '{ "policy": . }' ./policies/authority.hcl)
curl \
    --header "X-Vault-Token: root" \
    --request PUT \
    --data "$authority_policy" \
    http://127.0.0.1:8200/v1/sys/policy/authority


## User config
# vault auth enable jwt
curl \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"type": "jwt"}' \
    http://127.0.0.1:8200/v1/sys/auth/jwt

mkdir -p $settingsDir
openssl genrsa -out $settingsDir/jwt_privkey.pem 2048
openssl rsa -in $settingsDir/jwt_privkey.pem -outform PEM -pubout -out $settingsDir/jwt_pubkey.pem
vault write auth/jwt/config jwt_validation_pubkeys=@$settingsDir/jwt_pubkey.pem
# jwt_accessor="$(vault auth list | awk '/^jwt/ {print $3}')"
jwt_accessor="$(curl --header "X-Vault-Token: ..." http://127.0.0.1:8200/v1/sys/auth | awk '/^jwt/ {print $3}')"
cat > ./policies/user.hcl << EOF
path "avn-vault/user/{{identity.entity.aliases.${jwt_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF
# vault policy write user ./policies/user.hcl
user_policy=$(jq -Rs '{ "policy": . }' ./policies/user.hcl)
curl \
    --header "X-Vault-Token: root" \
    --request PUT \
    --data "$user_policy" \
    http://127.0.0.1:8200/v1/sys/policy/user

## Add initial authority and write configs
# vault write auth/userpass/users/$authority_username username=$authority_username password=$authority_password policies="authority"
curl \
    --header "X-Vault-Token: root" \
    --request PUT \
    --data '{"type": "userpass", "username": "$(authority_username)", "password": "$(authority_password)", "policies": "authority"}' \
    http://127.0.0.1:8200/v1/auth/userpass/users/$authority_username

# vault write avn-vault/authority/$authority_username name=$authority_username mnemonic="$authority_mnemonic"

curl -s \
    --header "X-Vault-Token: root" \
    --request POST \
    --data '{"name": "$(authority_username)", "mnemonic": "vehicle cycle cave thumb worry charge social flash mansion clerk film height"}' \
    http://127.0.0.1:8200/v1/avn-vault/authority/$authority_username > /dev/null

jq --arg u $url --arg r $role_id --arg s $secret_id --arg a $authority_username --arg p $authority_password '{"url": $u, "role_id": $r, "secret_id": $s, "authority_username": $a, "authority_password": $p}' > $settingsDir/config.json
yq eval -P $settingsDir/config.json > $settingsDir/config.yaml

## we should revoke root powers after setup but this will prevent running CLI commands for now
# vault token revoke root
