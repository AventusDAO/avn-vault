# Uses multi-stage build to combine the build artefacts from the avn-vault image
# https://docs.docker.com/develop/develop-images/multistage-build/
FROM avn-vault:latest as avn_vault
FROM alpine:3.12

RUN apk add --no-cache \
    jq \
    bash \
    curl \
    openssl

# Copy the build artefacts from the image in the first stage
COPY --from=avn_vault /vault/plugins/avn-vault /vault/plugins/avn-vault

COPY vault/policies/app.hcl /vault/policies/app.hcl

RUN chmod -R 777 /vault/plugins

RUN chmod -R 777 /vault/policies

WORKDIR /vault

COPY vault/init.sh .