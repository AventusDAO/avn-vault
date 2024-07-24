# First stage: build the avn-vault plugin
FROM golang:1.16.6-alpine3.14 as avn_vault_builder

# Install necessary packages
RUN apk add --no-cache git

# Set the working directory
WORKDIR /vault-src/

# Copy the source code into the container
COPY . .

# Build the plugin
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -a -o plugins/avn-vault