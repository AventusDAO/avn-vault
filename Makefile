SHELL=/bin/bash

build-dev:
	@cd src/vault && go build -o plugins/avn-vault


start-dev:	build-dev
	@cd src/vault && vault server -dev -dev-root-token-id=root -config=configs/dev.hcl &


stop:
	@if pgrep vault; then sudo pkill -9 vault; fi


build-prod:
	@cd src/vault && CGO_ENABLED=1 GOOS=linux go build -a -o plugins/avn-vault && sudo /sbin/setcap cap_ipc_lock=+ep plugins/avn-vault


start-prod:	stop-prod	build-prod
	@cd src/vault && gnome-terminal -- vault server -config=configs/prod.hcl &


build-docker:
	@cd src/vault && CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault


start-docker:	build-docker
	@sh docker/start


stop-docker:	stop
	@sh docker/stop


stop-prod:	stop-docker
	@rm -rf src/vault/files


dev:	stop-docker	start-dev
	@cd src/vault && sh init.sh http://127.0.0.1:8200 ../app root


docker:	stop-docker	start-docker


prod:	start-prod
	@sleep 3 && cd src/vault && sh init-prod.sh http://127.0.0.1:8200 ../app


demo:
	@cd src/app && node demo.js
