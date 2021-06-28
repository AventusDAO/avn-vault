## Prerequisites
Node modules
```
npm install
```
Vault
```
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
sudo apt-get update && sudo apt-get install vault
```
Golang
```
sudo add-apt-repository ppa:longsleep/golang-backports
sudo apt update
sudo apt install golang-go
```
jq
```
sudo apt update
sudo apt install jq
```

## Local development
```
sudo make dev
```

## Docker
```
sudo make docker
```

## Production
```
sudo make prod
```

## Demo
Runs AvnVaultApp demo against any above setup:
```
make demo
```
