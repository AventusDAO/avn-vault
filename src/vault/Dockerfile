# Uses multi-stage build to build the avn-vault plugin
# https://docs.docker.com/develop/develop-images/multistage-build/
FROM golang:1.16.6-alpine3.14 as avn_vault_builder

COPY . /vault-src/

RUN	cd /vault-src/ && CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault

# Reset the contents of the docker image to the new base
FROM vault:1.7.3

# Copy the build artefacts from the first stage
COPY --from=avn_vault_builder /vault-src/plugins/avn-vault /vault/plugins/avn-vault

RUN mkdir -p /vault/configs
RUN touch /vault/configs/docker.hcl

RUN echo 'plugin_directory = "/vault/plugins"\n\
ui = true\n\
\n\
storage "file" {\n\
  path = "/vault/data"\n\
}\n\
\n\
telemetry {\n\
  disable_hostname = true\n\
  prometheus_retention_time = "12h"\n\
}' > /vault/configs/docker.hcl

#COPY ./configs/docker.hcl /vault/configs/docker.hcl

RUN chown -R vault.vault /vault && chmod -R 777 /vault/plugins

RUN vault --version

ENTRYPOINT ["vault", "server"]