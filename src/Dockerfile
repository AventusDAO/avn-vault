FROM alpine:3.12

COPY vault/plugin /vault

COPY vault/init.sh /vault

WORKDIR /vault

RUN pwd && ls -la