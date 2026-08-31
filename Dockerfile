# Dockerfile: ARM64 → x86_64 (Coffee Lake) Cross-Compilation Build Server
# Target: Intel 8th Gen i5 (i5-8250U / Skylake-Coffee Lake)

FROM gentoo/stage3-arm64:latest

LABEL maintainer="gentoo-binhost@localhost"
LABEL description="ARM64 to x86_64 cross-compilation build server for Gentoo"

# Install essential tools and dependencies
RUN apk add --no-cache \
    bash \
    coreutils \
    file \
    tar \
    gzip \
    bzip2 \
    xz \
    curl \
    wget \
    ca-certificates \
    && rm -rf /var/cache/apk/*

# Install crossdev and gcc for x86_64 target
RUN apk add --no-cache \
    crossdev:x86_64-pc-linux-gnu \
    gcc:x86_64-pc-linux-gnu \
    glibc-dev:x86_64-pc-linux-gnu \
    binutils:x86_64-pc-linux-gnu

# Configure crossdev for x86_64 target
RUN echo 'x86_64-pc-linux-gnu' > /etc/make.conf ARCH && \
    echo 'CFLAGS="-march=coffeelake -O2 -pipe -mtune=coffeelake"' >> /etc/make.conf && \
    echo 'CHOST="x86_64-pc-linux-gnu-gentoo"' >> /etc/make.conf

# Create directories for persistent storage (will be mounted)
RUN mkdir -p /var/db/repos/gentoo \
    && mkdir -p /var/cache/binpkgs \
    && chown root:root /var/db/repos/gentoo \
    && chmod 755 /var/db/repos/gentoo

# Create binhost directory structure
RUN mkdir -p /var/cache/binpkgs/stable \
    && mkdir -p /var/cache/binpkgs/testing \
    && chown root:root /var/cache/binpkgs \
    && chmod 755 /var/cache/binpkgs

# Install Nginx for serving binary packages
RUN apk add --no-cache nginx \
    && rm -rf /var/cache/apk/*

# Configure Nginx to serve binpkgs directory
RUN mkdir -p /etc/nginx/conf.d \
    && echo 'server {
    listen 80;
    server_name localhost;

    # Serve binary packages from cache
    location /binpkgs/ {
        alias /var/cache/binpkgs/;
        autoindex on;
        add_header Access-Control-Allow-Origin *;
        add_header Access-Control-Allow-Methods "GET, OPTIONS";
        add_header Access-Control-Allow-Headers "Range, If-Modified-Since";
    }

    # Enable HTTP Range requests for partial downloads
    if (§request_method = "OPTIONS") {
        return 204;
    }
}' > /etc/nginx/conf.d/default.conf

# Copy make.conf and world file templates
COPY make.conf /etc/make.conf
COPY world /root/world

# Set up entrypoint script for automated operations
RUN mkdir -p /entrypoint \
    && cat > /entrypoint/run.sh << 'EOF'
#!/bin/bash
set -e

echo "=== Gentoo Cross-Compilation Build Server ==="
echo "Starting services..."

# Synchronize Portage tree if not already synced
if [ ! -d /var/db/repos/gentoo/distfiles ]; then
    echo "Synchronizing Portage tree..."
    emerge --sync
fi

echo "Portage tree sync complete."

# Start Nginx
nginx -g "daemon off;" &
NGINX_PID=$!
echo "Nginx started with PID: $NGINX_PID"

# Wait for nginx to be ready
sleep 2

echo "=== Build server is ready ==="
echo "Access binary packages at: http://localhost/binpkgs/"
echo ""
echo "To rebuild all packages, run: /entrypoint/rebuild-all.sh"
EOF
RUN chmod +x /entrypoint/run.sh

# Copy rebuild script
COPY rebuild-all.sh /entrypoint/rebuild-all.sh
RUN chmod +x /entrypoint/rebuild-all.sh

# Set working directory and start services
WORKDIR /root
CMD ["/bin/bash", "-c", "/entrypoint/run.sh"]
