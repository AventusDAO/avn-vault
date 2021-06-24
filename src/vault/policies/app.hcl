path "auth/userpass/users/*" {
  capabilities = [ "create", "update", "read" ]
}

path "auth/jwt/*" {
  capabilities = [ "create", "update", "read" ]
}

path "auth/approle/*" {
  capabilities = [ "create", "update" ]
}

path "avn-vault/*" {
  capabilities = [ "create", "update", "read" ]
}

path "avn-vault/+/+/sign" {
  capabilities = [ "deny" ]
}