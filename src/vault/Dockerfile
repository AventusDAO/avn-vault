FROM vault:latest

#WORKDIR /nahu

COPY plugin/avn-vault /vault/plugins/avn-vault

#RUN chmod -R 777 /vault/plugin/
RUN chown -R vault.vault /vault && chmod -R 777 /vault/plugins

RUN pwd && ls -la
RUN ls -la /vault/plugins

#RUN ldd /vault/plugins/avn-vault

ENTRYPOINT vault server -dev -dev-plugin-dir=/vault/plugins/ -dev-listen-address="0.0.0.0:8200" -log-level=trace
