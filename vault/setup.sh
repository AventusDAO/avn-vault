#!/bin/bash
go build -o plugin/avn-vault
sleep 5
gnome-terminal -- vault server -dev -dev-root-token-id=root -dev-plugin-dir=./plugin
sleep 3
clear
export VAULT_ADDR='http://127.0.0.1:8200'
vault login root

vault secrets enable -path=avn-vault avn-vault
vault auth enable userpass
vault auth enable approle

userpass_accessor="$(vault auth list | awk '/^userpass/ {print $3}')"

cat > ./policies/authority.hcl << EOF
path "avn-vault/authority/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

cat > ./policies/user.hcl << EOF
path "avn-vault/accounts/{{identity.entity.aliases.${userpass_accessor}.name}}/sign" {
  capabilities = ["create", "update"]
}
EOF

vault policy write app ./policies/app.hcl
vault policy write authority ./policies/authority.hcl
vault policy write user ./policies/user.hcl

vault write auth/approle/role/avn-vault-app token_policies="app"
role_id=$(vault read auth/approle/role/avn-vault-app/role-id -format=json | jq -r '.data.role_id')
secret_id=$(vault write -f auth/approle/role/avn-vault-app/secret-id -format=json | jq -r '.data.secret_id')
vault_url="http://127.0.0.1:8200/v1/"
jq -n --arg b $vault_url --arg r $role_id --arg s $secret_id '{"vault_url": $b, "role_id": $r, "secret_id": $s}' > ../app/config.json

## we should revoke root powers after setup but this will prevent running CLI commands for now
# vault token revoke root
