FROM alpine:3.12

RUN apk add --no-cache \
    jq \
    bash \
    curl \
    openssl

COPY vault/plugins/avn-vault /vault/plugins/avn-vault

COPY vault/policies/app.hcl /vault/policies/app.hcl

#RUN chown -R vault.vault /vault && chmod -R 777 /vault/plugins
RUN chmod -R 777 /vault/plugins

RUN chmod -R 777 /vault/policies

WORKDIR /vault

COPY vault/init.sh .

RUN pwd && ls -la