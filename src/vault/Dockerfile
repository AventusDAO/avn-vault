# Uses multi-stage build to build the avn-vault plugin
# https://docs.docker.com/develop/develop-images/multistage-build/
FROM golang:1.16.6-alpine3.14 as avn_vault_builder

COPY . /vault-src/

WORKDIR /vault-src/

RUN	CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault

