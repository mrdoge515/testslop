#!/bin/bash
# host-scripts.sh - Host-side utility scripts for the build server

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTAINER_NAME="gentoo-binhost"

echo "========================================"
echo "  Gentoo Build Server Host Utilities"
echo "========================================"
echo ""

usage() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  rebuild-all     Rebuild all packages in the container"
    echo "  rebuild-pkg PKG Rebuild specific package(s)"
    echo "  sync            Synchronize Portage tree inside container"
    echo "  clean           Clean old binary packages (keep last N days)"
    echo "  status          Show container and build status"
    echo "  logs            Show recent container logs"
    echo "  help            Show this message"
    echo ""
}

rebuild_all() {
    echo "Rebuilding all packages..."
    docker compose exec "$CONTAINER_NAME" /entrypoint/rebuild-all.sh --all
}

rebuild_pkg() {
    local pkg="$1"
    if [ -z "$pkg" ]; then
        echo "Error: Package name required"
        return 1
    fi
    echo "Rebuilding package(s): $pkg"
    docker compose exec "$CONTAINER_NAME" /entrypoint/rebuild-all.sh "$pkg"
}

sync_portage() {
    echo "Synchronizing Portage tree..."
    docker compose exec "$CONTAINER_NAME" emerge --sync
}

clean_old_packages() {
    local days="${1:-7}"
    echo "Cleaning binary packages older than $days days..."
    docker compose exec "$CONTAINER_NAME" \
        find /var/cache/binpkgs -type f -mtime +$days -delete
}

show_status() {
    echo "=== Container Status ==="
    docker compose ps --format table
    echo ""
    echo "=== Disk Usage ==="
    docker compose exec "$CONTAINER_NAME" \
        du -sh /var/cache/binpkgs 2>/dev/null || echo "N/A"
    echo ""
    echo "=== Latest Build Output ==="
    docker compose logs --tail 50 "$CONTAINER_NAME"
}

show_logs() {
    docker compose logs --tail 100 "$CONTAINER_NAME"
}

case "${1:-help}" in
    rebuild-all)
        rebuild_all
        ;;
    rebuild-pkg|rebuild*)
        rebuild_pkg "$2"
        ;;
    sync)
        sync_portage
        ;;
    clean)
        clean_old_packages "${2:-7}"
        ;;
    status)
        show_status
        ;;
    logs)
        show_logs
        ;;
    help|--help|-h|*)
        usage
        ;;
esac
