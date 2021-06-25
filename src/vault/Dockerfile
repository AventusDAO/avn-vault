FROM vault:latest

COPY plugins/avn-vault /vault/plugins/avn-vault

COPY vault_server_config.hcl /vault/vault_server_config.hcl

RUN chown -R vault.vault /vault && chmod -R 777 /vault/plugins

ENTRYPOINT vault server -dev -dev-root-token-id=root -config=/vault/vault_server_config.hcl -dev-listen-address="0.0.0.0:8200" -log-level=trace

