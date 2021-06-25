SHELL=/bin/bash

build-local:
		@cd src/vault && go build -o plugins/avn-vault

build-docker: 
		@cd src/vault && CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault

local-server: build-local
		@cd src/vault && vault server -dev -dev-root-token-id=root -config=vault_server_config.hcl
	
local-init:
		@cd src/vault && sh init.sh http://127.0.0.1:8200

demo:
		@cd src/app && node demo.js


docker-init:
		@cd src/vault && sh init.sh http://vault-dev:8200
