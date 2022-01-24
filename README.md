## Prerequisites
Node modules
```
npm install
```
Vault
```shell
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
sudo apt-get update && sudo apt-get install vault
```
Golang
```shell
sudo add-apt-repository ppa:longsleep/golang-backports
sudo apt update
sudo apt install golang-go
```
jq
```
sudo apt update
sudo apt install jq
```
### Install Docker engine or Docker Desktop
 - https://docs.docker.com/engine/install/
 - https://docs.docker.com/engine/install/linux-postinstall/

## Execution Environment Options
### Local development
To start an instance of Vault in local dev mode, you can run:
```
sudo make dev
```

This sets up an instance that is already initialized and so you don't have to run any scripts.
Vault runs entirely in memory and starts unsealed with a simple unseal key.
It runs in dev mode with a root token whose id is `root`.


You can stop this service by running
```
make stop
```

### Docker
To start Vault running in docker as specified by the default file `docker-compose.yml` run
```
make docker
```

This builds and initializes the Vault instance. It runs in the same dev mode as the local version, also with a root
token whose id is `root`.

### Docker Prod
This also runs a Vault instance in a Docker container, but it applies further configuration to emulate a prod environment. This does _not run_ in dev mode, and requires unsealing.

### What environment to pick?
For development, you probably want to go with Docker Prod, since you can develop and test locally in an environment that mirrors what we want to do in production. You will need to have a valid TLS certificate for this.

It is better to use a target like
```
make docker-prod
```
because this will stop the docker services before restarting them.
Running `make start-prod-docker` instead could be misleading, if you are still doing development.
Any changes to the code would only be visible after you stop and restart the services. If you use `make start-prod-docker` to test after each code change, you'll run into a situation where the service is never stopped: `make` will detect the service is already running and reuse that container, without the latest changes.

In order to check the logs of an execution in this environment, type
```
docker-compose logs
```
If you only care for the initialization logic, you can restrict the logs to
```
docker-compose logs vault-dev-init
```

### TLS Certificate configuration
TBD

## Multi stage builds
 - https://docs.docker.com/develop/develop-images/multistage-build/

To build & initialize the image run:
```
make docker
```
## vault-ui
After running an instance of vault, locally or via docker, you can access the vault-ui from http://localhost:8200/ui/

For dev deployments sign in with Token method and `root` as the token value

## Demo
Runs AvnVaultApp demo against any above setup:
```
make demo
```
## Initialization Scripts
All initialization scripts take a single optional parameter as input, an .env file that specifies some environment variables. The scripts expect the environment variables to already be defined in the environment or provide a .env file that defines them.
### [init-vault.sh](src/vault/init-vault.sh)
This script initializes a new instance of vault. When running vault in dev mode, you don't have to run this as the vault instance gets automatically initialized. On all other instances this needs to be run only once.

Official documentation:
- https://www.vaultproject.io/docs/commands/operator/init
- https://www.vaultproject.io/docs/commands/operator/init#common-options

The init script will check if the server is initialized before performing the operation. Upon succesful run, a file will be created with the init information in `${config_output}/init.json`. This file contains the root & unseal tokens which are needed for follow up operations. By default the values of these tokens are not encrypted or protected. If the `gpg_key` environment variable is set with a GPG public key, then the token values in the response will be encrypted. See the `common-options` link from vault provided for further information.

Sample response:
```json
{
  "keys": [
    "..."
  ],
  "keys_base64": [
    "..."
  ],
  "root_token": "..."
}
```

If `enable_auto_unseal` is set to `true` the script will try to initialize an instance that is configured to use auto-unseal. The same principles for GPG encryption applies, but the request and response must have the `recovery_` prefix.

Sample response with auto-unseal:
```json
{
  "keys": [],
  "keys_base64": [],
  "recovery_keys": [
    "..."
  ],
  "recovery_keys_base64": [
    "..."
  ],
  "root_token": "..."
}
```
### [init-unseal.sh](src/vault/init-unseal.sh)

The unseal script unseals a running instance of vault.
Official documentation:
- https://www.vaultproject.io/docs/concepts/seal

Upon startup, vault is sealed. The `init-unseal.sh` script will unseal the vault using the value from the `UNSEAL_KEY` environment variable. The script will check if the vault instance is sealed, before attempting to unseal.

When using the production config, we use the auto-unseal mechanism in combination with AWS KMS. If you need to migrate from a Shamir seal (default sealing mechanism of Vault), set the `enable_auto_unseal` variable to `true` in the script environment.

### [init.sh](src/vault/init.sh)

This script will initialize the vault instance with the roles, policies and authorities needed and will also register the avn-vault plugin. It requires the `vault_root_token` variable to be set with the root token crated during the vault initialization.

This script needs to be run on all installations, only once after the vault is initialized and unsealed.

*Note*: If the relayer and authority users are not defined in the environment, the script will skip their creation and will not enable userpass authentication on the server, allowing the application role to access the user keys without further authentication.

### [init-prod.sh](src/vault/init-prod.sh)

A script to create a production level vault setup. It will attempt to run the above scripts in this order:
- init-vault.sh
- init-unseal.sh
- init.sh

The script will set the unseal and root token variables where needed before calling the scripts.
If `gpg_key` is provided then it will stop after init-vault step and the user needs to decrypt the information and call the rest of the scripts manually.

### GPG token encryption
#### Retrieving a public key
```shell
gpg --list-keys
# locate the ID of the key you want to use in the above list, and export it with the command below
gpg --export <key-id> | base64 -w 10000
```
#### Decrypting a gpg encrypted token
Retrieve the value you wish to decode (`keys_base64` for seal tokens, `root_token` for the root token)
```shell
echo "<encrypted-value>" | base64 --decode | gpg -dq
```

### Vault server health check

You can query a vault server and see its current status with this command:
```shell
curl -s http://<vault-server>:8200/v1/sys/health | jq
curl -s https://<vault-server-with-tls>:8200/v1/sys/health | jq
```
Sample response:
```json
{
  "initialized": true,
  "sealed": false,
  "standby": false,
  "performance_standby": false,
  "replication_performance_mode": "disabled",
  "replication_dr_mode": "disabled",
  "server_time_utc": 1628066942,
  "version": "1.7.3",
  "cluster_name": "vault-cluster-079b6632",
  "cluster_id": "52794b3e-6087-8cba-c04d-d28eb7f9a446"
}
```
This is very useful for investigation and uptime/monitoring of a server.
## Production
```shell
sudo make prod
```
or if you want to use docker
```shell
# Resets data and starts production configuration
make docker-prod
```

### TLS Configuration
Production configuration has TLS enabled. You will need to add the `vault.crt` and `vault.key` in `src/vault/configs/tls_cert` folder.
You can generate a valid certificate using [certbot](https://certbot.eff.org/) for free. You will need to create a DNS entry as part of the process, as part of a challenge to verify ownership of the domain, with values that the certbot will provide.
To create the DNS entry, you will need to have access to the DNS host service. Currently aventus.io is being hosted by AWS Route 53, in the Aventus account.


The alternative option is to generate a self signed certificate and there are instructions later in this section that will guide you through.

If you wish to disable TLS, remove these lines in the [production configuration](src/vault/configs/prod.hcl):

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
### Upgrading avn-vault plugin

To upgrade avn-vault plugin without stopping vault do the following:
 - Build a new version of the avn-plugin binary and make sure the new binary is copied in the designated "plugins" folder alongside the old plugin
 - Update `plugin_upgrade.env` so the path and file names link to the new binary you have built
 - From the root of the codebase run
 ```
 make upgrade-plugin
 ```
