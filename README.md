### Verification Tool
```
npm install
```
Then cd into either `ecdsa` or `sr25519` and create a test message to sign (install Golang if required):
```
go run sign.go "test message"
```
Then append the output as arguments to:
```
node verify.js
```
or (if the above fails):
```
node -r esm verify.js
```

### Vault Plugin

Install Vault:
```
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
sudo apt-get update && sudo apt-get install vault
```
Then run the vault plugin setup (builds the plugin and starts a local Vault server in dev mode with the plugin included):
```
cd vault
sh setup.sh
```
Lastly set the address for the dev mode server you started:
```
export VAULT_ADDR='http://127.0.0.1:8200'
```

#### Account commands
To create a new account (which generates its own internal key pair and returns the public key):
```
vault write avn-vault/accounts/test_account name="test_account"
```
To sign a message from the above account:
```
vault write avn-vault/accounts/test_account/sign message="test message"
```
To get the public key of an account:
```
vault read avn-vault/accounts/test_account
```
The returned public key and signed message should pass the sr25519 verification tool

#### Authority commands
To create a new authority:
```
vault write avn-vault/authority/test_authority name="test_authority" mnemonic="vehicle cycle cave thumb worry charge social flash mansion clerk film height"
```
To sign a message from an authority:
```
vault write avn-vault/authority/test_authority/sign message="test message"
```
To get the address of an authority:
```
vault read avn-vault/authority/test_authority
```
The returned address and signed message should pass the ecdsa verification tool