## Prerequisites
Install node modules
```
npm install
```
Install Vault
```
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
sudo apt-get update && sudo apt-get install vault
```
Install Golang

## Verification Tool

cd into either `ecdsa` or `sr25519` and create a test message to sign:
```
go run sign.go "test message"
```
and append the output as arguments (eg: `node verify.js "test message" 0x04617... 0xf40a5...`) to:
```
node verify.js
```
or (if the above fails):
```
node -r esm verify.js
```

## Vault Plugin

First run the setup script to configure and start a local vault server:
```
cd vault
sh setup.sh
```

### Demo
To run the demo app:
```
cd app
node demo.js
```

### CLI
Set the address for the dev mode server you started:
```
export VAULT_ADDR='http://127.0.0.1:8200'
```
#### Account commands
To create a new AVN account with substrate sr25519 keypair:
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
To create a new authority (signing authority for Ethereum contract) using its seed phrase:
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
