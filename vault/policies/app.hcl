path "auth/userpass/users/*" {
  capabilities = [ "create", "read", "update", "delete", "list" ]
}

path "auth/approle/*" {
  capabilities = [ "create", "read", "update", "delete", "list" ]
}

path "avn-vault/*" {
  capabilities = [ "create", "read", "update", "delete", "list" ]
}

path "avn-vault/+/+/sign" {
  capabilities = [ "deny" ]
}