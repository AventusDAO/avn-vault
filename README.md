# Prerequisites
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

# Dev
## Local
Start a local vault server:
```
make local
```
To run the AvnVaultApp demo against the local server:
```
make demo
```

## Docker
To run vault in a docker container:
```
make docker
```
To run the AvnVaultApp demo against the docker container:
```
make demo
```

## Remote
Start the remote server:
```
make start-remote
```
In a separate terminal initialise the remote vault:
```
make remote-int
```
