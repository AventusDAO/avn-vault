FROM vault:latest

COPY plugins/avn-vault /vault/plugins/avn-vault

COPY configs/docker.hcl /vault/configs/docker.hcl

RUN chown -R vault.vault /vault && chmod -R 777 /vault/plugins

ENTRYPOINT vault server -dev -dev-root-token-id=root -config=/vault/configs/docker.hcl -dev-listen-address="0.0.0.0:8200" -log-level=trace