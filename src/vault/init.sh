#!/bin/bash

# setup vars
localhost_url="http://127.0.0.1:8200/v1/"
vault_root_token="$3"
vault_url="$1/v1"
authority_username="test_authority"
authority_password="password"
authority_mnemonic="vehicle cycle cave thumb worry charge social flash mansion clerk film height"
relayer_username="test_relayer"
relayer_password="password"
relayer_mnemonic="save until belt resemble track pair case tent confirm submit rural first"


# vault setup
echo "Registering avn-vault plugin"
SHA256=$(sha256sum ./plugins/avn-vault | cut -d ' ' -f1)
plugin_registration_data=$(jq -n --arg s $SHA256 '{"command": "avn-vault", "sha256": $s}')
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -X PUT \
    -d "$plugin_registration_data" \
    $vault_url/sys/plugins/catalog/secret/avn-vault


echo "Enabling avn-vault plugin"
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -X POST \
    -d '{"type": "plugin", "plugin_name": "avn-vault", "config": {"force_no_cache": true }}' \
    $vault_url/sys/mounts/avn-vault


echo "Enabling vault approle auth method"
curl \
    -H "X-Vault-Token: $vault_root_token" \
    -X POST \
    -d '{"type": "approle"}' \
    $vault_url/sys/auth/approle


echo "Adding app policy"
app_policy=$(jq -Rs '{ "policy": . }' ./policies/app.hcl)
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$app_policy" \
    $vault_url/sys/policy/app


echo "Creating 'avn-vault-app' approle"
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"policies": ["app"]}' \
    $vault_url/auth/approle/role/avn-vault-app


echo "Getting 'avn-vault-app' role_id"
app_role_id=$(curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -X GET \
    $vault_url/auth/approle/role/avn-vault-app/role-id | jq -r '.data.role_id')


echo "Getting 'avn-vault-app' secret_id"
app_secret_id=$(curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -X POST \
    -d '{}' \
    $vault_url/auth/approle/role/avn-vault-app/secret-id | jq -r '.data.secret_id')


echo "Enabling vault userpass auth method"
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d '{"type": "userpass"}' \
    $vault_url/sys/auth/userpass


echo "Injecting user identity macro into authority policy path"
userpass_accessor="$(curl -H "X-Vault-Token: $vault_root_token" $vault_url/sys/auth | jq -r '.["userpass/"].accessor')"
cat > ./policies/authority.hcl << EOF
path "avn-vault/authority/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF


echo "Adding authority policy"
authority_policy=$(jq -Rs '{ "policy": . }' ./policies/authority.hcl)
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_policy" \
    $vault_url/sys/policy/authority

echo "Creating new vault user: '$authority_username'"
authority_user_data=$(jq -n --arg t "userpass" --arg u $authority_username --arg p $authority_password --arg a "authority" '{"type": $t, "username": $u, "password": $p, "policies": $a}')
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_user_data" \
    $vault_url/auth/userpass/users/$authority_username


echo "Creating new avn-vault account for '$authority_username' from mnemonic"
authority_ecdsa_data=$(jq -n --arg n $authority_username --arg m "$authority_mnemonic" '{"name": $n, "mnemonic": $m}')
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$authority_ecdsa_data" \
    $vault_url/avn-vault/authority/$authority_username > /dev/null


echo "Injecting user identity macro into relayer policy path"
userpass_accessor="$(curl -H "X-Vault-Token: $vault_root_token" $vault_url/sys/auth | jq -r '.["userpass/"].accessor')"
cat > ./policies/relayer.hcl << EOF
path "avn-vault/relayer/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF


echo "Adding relayer policy"
relayer_policy=$(jq -Rs '{ "policy": . }' ./policies/relayer.hcl)
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$relayer_policy" \
    $vault_url/sys/policy/relayer

echo "Creating new vault user: '$relayer_username'"
relayer_user_data=$(jq -n --arg t "userpass" --arg u $relayer_username --arg p $relayer_password --arg a "relayer" '{"type": $t, "username": $u, "password": $p, "policies": $a}')
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$relayer_user_data" \
    $vault_url/auth/userpass/users/$relayer_username


echo "Creating new avn-vault account for '$relayer_username' from mnemonic"
relayer_ecdsa_data=$(jq -n --arg n $relayer_username --arg m "$relayer_mnemonic" '{"name": $n, "mnemonic": $m}')
curl \
    -H "X-Vault-Request: true" \
    -H "X-Vault-Token: $vault_root_token" \
    -H "Content-type: application/json" \
    -X POST \
    -d "$relayer_ecdsa_data" \
    $vault_url/avn-vault/relayer/$relayer_username > /dev/null

# config output
echo "writing json and yaml configs"
jq -n --arg u $localhost_url --arg r $app_role_id --arg s $app_secret_id --arg au $authority_username --arg ap $authority_password --arg ru $relayer_username --arg rp $relayer_password '{"vault_url": $u, "app_role_id": $r, "app_secret_id": $s, "authority_username": $au, "authority_password": $ap, "relayer_username": $ru, "relayer_password": $rp}' > $2/config.json
cat > $2/config.yaml << EOF
vault_url: $localhost_url
app_role_id: $app_role_id
app_secret_id: $app_secret_id
authority_username: $authority_username
authority_password: $authority_password
relayer_username: $relayer_username
relayer_password: $relayer_password
EOF


echo "\e[31mYOU SHOULD REVOKE ROOT POWERS AFTER SETUP!\e[0m"
