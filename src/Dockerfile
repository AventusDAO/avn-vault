FROM alpine:3.12

RUN apk add --no-cache \
    jq \
    bash

WORKDIR /vault

COPY vault/init.sh .

RUN pwd && ls -la