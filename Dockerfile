# ./src/Dockerfile
FROM alpine:latest

# Install necessary tools
RUN apk add --no-cache bash

# Copy the initialization script
COPY init.sh /init.sh

# Make the script executable
RUN chmod +x /init.sh

# Set the working directory
WORKDIR /vault

# Command to run the initialization script
CMD ["/init.sh", "/vault/envfile"]