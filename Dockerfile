# ./src/vault/Dockerfile
FROM avn-vault:latest

# Add capabilities
RUN apt-get update && apt-get install -y --no-install-recommends \
    libcap2-bin && \
    setcap cap_ipc_lock=+ep /usr/local/bin/vault

# Copy the configuration file
COPY configs/docker.hcl /vault/configs/docker.hcl

# Set environment variables
ENV VAULT_ADDR=http://0.0.0.0:8200

# Command to run vault in dev mode
CMD ["vault", "server", "-dev", "-dev-root-token-id=root", "-config=/vault/configs/docker.hcl", "-dev-listen-address=0.0.0.0:8200", "-log-level=trace"]

# Expose the Vault port
EXPOSE 8200