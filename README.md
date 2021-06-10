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
#### Vault Plugin Commands
First set the address for the dev mode server you started:
```
export VAULT_ADDR='http://127.0.0.1:8200'
```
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
The returned public key and signed message should pass the verification tool