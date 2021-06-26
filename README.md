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

## Local
Start a local vault server:
```
sudo make local
```

## Docker
To run vault in a docker container:
```
sudo make docker
```

## Remote
Start a remote server:
```
sudo make remote
```

## Demo
To run the AvnVaultApp demo against any of the above setups:
```
make demo
```
