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
```
sudo add-apt-repository ppa:longsleep/golang-backports
sudo apt update
sudo apt install golang-go
```
Install jq
```
sudo apt update
sudo apt install jq
```

## Dev
Start a local vault server:
```
make local-server
```
In a separate terminal initialise vault and run the AvnVaultApp demo:
```
make local-init
make demo
```

### Docker dev
To run vault in a docker container, run:
```
make docker
```
