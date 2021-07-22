# Listener for incoming https connections
listener "tcp" {
    address = "0.0.0.0:8200"
    tls_min_version = "tls12"
    tls_cert_file = "/etc/certs/vault.crt"
    tls_key_file  = "/etc/certs/vault.key"
}

ui = true

storage "file" {
  path = "/mnt/vault/data"
}

default_lease_ttl = "15m"
max_lease_ttl = "1h"
api_addr = "http://127.0.0.1:8200"
# Production & Docker path for plugins
plugin_directory = "/vault/plugins"
# Plugin path when running make prod
# plugin_directory = "./plugins"