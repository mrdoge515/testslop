#!/bin/bash
# setup.sh - Automated Setup Script for Gentoo Build Server
# Run this on the ARM64 host before starting the container

set -e

echo "========================================"
echo "  Gentoo Cross-Compilation Build Server"
echo "  Automated Setup Script"
echo "========================================"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTAINER_NAME="gentoo-binhost"

colorize() {
    local color="$1"
    shift
    echo -e "\033[${color}$*\033[0m"
}

info() { colorize "32" "$*"; }
warn() { colorize "33" "$*"; }
error() { colorize "31" "$*"; exit 1; }
success() { colorize "32" "✓ $*"; }

# Check if Docker is running
if ! command -v docker &> /dev/null; then
    error "Docker is not installed. Please install Docker first."
fi

info "Checking Docker status..."
docker info > /dev/null 2>&1 || error "Docker daemon is not running."
success "Docker is ready."

# Create persistent storage directories
info "Creating persistent storage directories..."
mkdir -p "$SCRIPT_DIR/portage-tree/gentoo"
mkdir -p "$SCRIPT_DIR/binpkgs/stable"
mkdir -p "$SCRIPT_DIR/binpkgs/testing"
success "Storage directories created."

echo ""
info "Directory structure:"
tree "$SCRIPT_DIR" 2>/dev/null || find "$SCRIPT_DIR" -type d | head -20

echo ""
read -p "Do you want to build and start the container now? [y/N] " -n 1 -r
if [[ $REPLY =~ ^[Yy]$ ]]; then
    info "Building Docker image..."
    docker compose build --no-cache || warn "Build failed, trying with cached layers..."
    docker compose build
    
    info "Starting container..."
    docker compose up -d --build
    
    # Wait for container to be ready
    sleep 10
    
    info "Verifying container health..."
    if docker compose ps | grep -q "$CONTAINER_NAME.*Up"; then
        success "Container is running!"
        echo ""
        info "Access binary packages at:"
        echo "  http://localhost:8080/binpkgs/stable/"
        echo "  http://localhost:8080/binpkgs/testing/"
        echo ""
        info "To rebuild all packages, run:"
        echo "  docker compose exec $CONTAINER_NAME /entrypoint/rebuild-all.sh --all"
    else
        error "Container failed to start. Check logs with: docker compose logs"
    fi
else
    warn "Setup cancelled by user."
fi

echo ""
info "Next steps:"
echo "  1. Configure Caddy reverse proxy on host"
echo "  2. Add binhost to client's /etc/portage/binrepos.conf/custom.conf"
echo "  3. Run 'docker compose exec $CONTAINER_NAME emerge --sync' to sync Portage tree"
