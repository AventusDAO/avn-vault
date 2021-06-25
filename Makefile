SHELL=/bin/bash

build-local:
		@cd src/vault && go build -o plugins/avn-vault

build-docker:
		@cd src/vault && CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault

local-server: build-local
		@cd src/vault && vault server -dev -dev-root-token-id=root -config=vault_local_server_config.hcl

local-init:
		@cd src/vault && sh init.sh http://127.0.0.1:8200 '../app'

demo:
		@cd src/app && node demo.js

docker: build-docker
		@sh docker/start

remote-server: build-local
		@cd src/vault && vault server -dev-root-token-id=root -config=vault_remote_server_config.hcl
