listener "tcp" {
    address = "0.0.0.0:8200"
    tls_disable = true
}
ui = true

backend "file" {
    path = "files"
}

default_lease_ttl = "15m"
max_lease_ttl = "1h"
api_addr = "http://127.0.0.1:8200"
plugin_directory = "./plugins"