# Listener for incoming https connections
listener "tcp" {
    address = "0.0.0.0:8200"
    tls_min_version = "tls12"
    tls_cert_file = "/vault/certs/vault.crt"
    tls_key_file  = "/vault/certs/vault.key"
}

ui = true

storage "file" {
  path = "/vault/data"
}

telemetry {
  disable_hostname = true
  prometheus_retention_time = "12h"
}

default_lease_ttl = "15m"
max_lease_ttl = "1h"

log_level = "trace"

# api_addr needs to be set to register a plugin. Without TLS that can be http://127.0.0.1:8200
# when using TLS it should be the full url of the server, for example https://internal.avn-vault.aventus.io:8200
# The value can be set also with the VAULT_API_ADDR environment variable
# api_addr = ""

# Production & Docker path for plugins
plugin_directory = "/vault/plugins"
# Plugin path when running make prod
# plugin_directory = "./plugins"