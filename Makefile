SHELL=/bin/bash

# --- Docker Utils ---
start-docker:
	@sh docker/start

stop-docker:
	@sh docker/stop -v

docker:	stop-docker	start-docker

# --- Dev Mode ---
build-dev:
	@cd src/vault && go build -o plugins/avn-vault

start-dev:	build-dev
	@cd src/vault && vault server -dev -dev-root-token-id=root -config=configs/dev.hcl &

stop:
	@if pgrep vault; then sudo pkill -9 vault; fi

dev:	stop-docker	start-dev
	@cd src/vault && ./init.sh ../../vault.env.filefortests

# --- Prod Mode ---
build-prod:
	@cd src/vault && CGO_ENABLED=1 GOOS=linux go build -a -o plugins/avn-vault && sudo /sbin/setcap cap_ipc_lock=+ep plugins/avn-vault

start-prod:	stop-prod	build-prod
	@cd src/vault && vault server -config=configs/prod.hcl 2>/dev/null &

stop-prod:	stop-docker
	@rm -rf src/vault/files

prod:	start-prod
	@sleep 3 && cd src/vault && ./init-prod.sh vault.env.filefortests

# --- Docker Prod Mode ---
start-prod-docker:
	docker-compose -f docker-compose.yml -f docker-compose-prod-emulation.yml up --build -d

docker-prod:	stop-docker	start-prod-docker

# --- Miscellaneous ---

demo:
	@cd src/app && node demo.js

demo_gateway:
	@cd src/app && node demo_gateway.js

upgrade-plugin:
	@cd src/vault && ./upgrade_plugin.sh ../../plugin_upgrade.env

