SHELL=/bin/bash

build-local:
				@cd src/vault && go build -o plugins/avn-vault


start-local: 	build-local
				@cd src/vault && vault server -dev -dev-root-token-id=root -config=configs/local.hcl &


stop:
				@if pgrep vault; then sudo pkill -9 vault; fi


local: 			stop-docker		start-local
				@cd src/vault && sh init.sh http://127.0.0.1:8200 ../app root


build-remote:
				@cd src/vault && CGO_ENABLED=1 GOOS=linux go build -a -o plugins/avn-vault && sudo /sbin/setcap cap_ipc_lock=+ep plugins/avn-vault


start-remote:	stop-remote		build-remote
				@cd src/vault && vault server -config=configs/remote.hcl &


stop-remote: 	stop-docker
				@rm -rf src/vault/files

remote-init:
				@cd src/vault && sh init-prod.sh http://127.0.0.1:8200 ../app

remote:			start-remote	remote-init


build-docker:
				@cd src/vault && CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault


start-docker: 	build-docker
				@sh docker/start


stop-docker: 	stop
				@sh docker/stop


docker: 		stop-docker		start-docker


demo:
				@cd src/app && node demo.js
		