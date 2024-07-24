# First stage: build the avn-vault plugin
FROM golang:1.16.6-alpine3.14 as avn_vault_builder

# Set the working directory
WORKDIR /vault-src/

# Copy the source code into the container
COPY . .

COPY configs/docker.hcl /vault/configs/docker.hcl

# Build the plugin with detailed error messages
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o plugins/avn-vault || { echo 'Build failed'; exit 1; }

# Second stage: set up Vault
FROM vault:1.10.3

# Create directories for Vault configurations and data
RUN mkdir -p /vault/plugins /vault/configs /vault/data

# Copy the built plugin from the first stage
COPY --from=avn_vault_builder /vault-src/plugins/avn-vault /vault/plugins/avn-vault
COPY --from=avn_vault_builder /vault/configs/docker.hcl /vault/configs/docker.hcl

# Write the Vault configuration to a file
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

# Expose the Vault HTTP API port
EXPOSE 8200

# Set Vault configuration file environment variable
ENV VAULT_CONFIG_PATH=/vault/configs/docker.hcl

COPY configs/docker.hcl /vault/configs/docker.hcl

# Set the entrypoint to run Vault with the specified configuration
ENTRYPOINT ["vault", "server", "-config=/vault/configs/docker.hcl"]