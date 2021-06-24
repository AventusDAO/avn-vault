FROM vault:latest

COPY plugins/avn-vault /vault/plugins/avn-vault

COPY vault_server_config.hcl /vault/vault_server_config.hcl

#RUN chmod -R 777 /vault/plugin/
RUN chown -R vault.vault /vault && chmod -R 777 /vault/plugins

RUN pwd && ls -la
RUN ls -la /vault

#RUN ldd /vault/plugins/avn-vault

ENTRYPOINT vault server -dev -dev-root-token-id=root -config=/vault/vault_server_config.hcl -dev-listen-address="0.0.0.0:8200" -log-level=trace

