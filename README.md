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
### Install Docker engine or Docker Desktop
 - https://docs.docker.com/engine/install/
 - https://docs.docker.com/engine/install/linux-postinstall/

### Multi stage builds
 - https://docs.docker.com/develop/develop-images/multistage-build/

To build & initialize the image run:
```
make docker
```
Access the vault-ui from http://localhost:8200/ui/

For dev deployments sign in with Token method and `root` as the token value

## Demo
Runs AvnVaultApp demo against any above setup:
```
make demo
```

## Production
```
sudo make prod
```
or if you want to use docker
```
# Resets data and starts production configuration
make docker-prod
```

### TLS Configuration
Production configuration has TLS enabled. You will need to add the `vault.crt` and `vault.key` in `src/vault/configs/tls_cert` folder. If you need to generate a self signed certificate there are instructions later in this section that will guide you through.

If you wish to disable it, remove these lines in the [production configuration](src/vault/configs/prod.hcl):

```
    tls_min_version = "tls12"
    tls_cert_file = "/vault/certs/vault.crt"
    tls_key_file  = "/vault/certs/vault.key"
```
and replace with
```
tls_disable = true
```

### Generation of self-signed certificate

**important note:** Self signed certificates need to be installed on all clients that send requests to the server.

After generating the certificate, uncomment these lines from the init container [Dockerfile](src/Dockerfile)
```
# Uncomment these if you want to add a self-signed certificate
# COPY vault/configs/tls_cert/vault.crt /usr/local/share/ca-certificates/vault.crt
# RUN update-ca-certificates
```

Please note there are password fields in the generation steps bellow. The instructions are using a default value, do not use the same in production.

```
cd src/vault/configs/tls_cert/
openssl genrsa -aes256 -passout pass:vault-ca-pass -out vault.pass.key 4096
openssl rsa -passin pass:vault-ca-pass -in vault.pass.key -out vault.key
openssl req -new -key vault.key -out vault.csr
```
Some sample values, not to be used in production:
```
Country Name (2 letter code) [AU]:UK
State or Province Name (full name) [Some-State]:London
Locality Name (eg, city) []:London
Organization Name (eg, company) [Internet Widgits Pty Ltd]:Aventus.io
Organizational Unit Name (eg, section) []:devops
Common Name (e.g. server FQDN or YOUR name) []:internal.avn-vault.aventus.io
Email Address []:devops@aventus.io

Please enter the following 'extra' attributes
to be sent with your certificate request
A challenge password []:pass
An optional company name []:Aventus
```
Then run
```
openssl x509 -req -sha256 -days 365 -in vault.csr -signkey vault.key -out vault.crt
```
If you want to access the vault server from your browser or send request from your host machine, then edit `/etc/hosts` and `internal.avn-vault.aventus.io` to resolve to localhost
```
127.0.0.1       localhost internal.avn-vault.aventus.io
```
