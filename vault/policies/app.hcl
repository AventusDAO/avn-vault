path "auth/userpass/users/*" {
  capabilities = [ "create", "update" ]
}

path "auth/approle/*" {
  capabilities = [ "create", "update" ]
}

path "avn-vault/*" {
  capabilities = [ "create", "update" ]
}

path "avn-vault/+/+/sign" {
  capabilities = [ "deny" ]
}