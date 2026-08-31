#!/bin/bash
# rebuild-all.sh - Automated Binary Package Build Script
# Usage: /entrypoint/rebuild-all.sh [packages...] [options]

set -e

echo "========================================"
echo "  Gentoo Cross-Compilation Rebuild Tool"
echo "========================================"
echo ""

# Default options
BUILD_ALL=0
CLEAN_BUILD=1
SKIP_SYNC=0
DRY_RUN=0
VERBOSE=0

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --all)
            BUILD_ALL=1
            shift
            ;;
        --clean)
            CLEAN_BUILD=1
            shift
            ;;
        --no-sync)
            SKIP_SYNC=1
            shift
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        *)
            PACKAGES+=("$1")
            shift
            ;;
    esac
done

# Function to log messages
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

# Function to build a single package
build_package() {
    local pkg="$1"
    
    if [ ${#PACKAGES[@]} -gt 0 ]; then
        # Build only specified packages
        :; \
    else
        # Build all packages in world file
        emerge --depclean --ask "${CLEAN_BUILD:+-N}" || true
        emerge --sync
        emerge --deep --newuse @world
    fi
}

# Main execution
if [ $DRY_RUN -eq 1 ]; then
    echo "[DRY RUN] No actual changes will be made."
else
    # Synchronize Portage tree if needed
    if [ $SKIP_SYNC -eq 0 ] && [ ! -d /var/db/repos/gentoo/distfiles ]; then
        log "Synchronizing Portage tree..."
        emerge --sync
    fi
    
    # Build packages
    build_package
fi

echo ""
echo "========================================"
echo "  Rebuild complete!"
echo "========================================"
echo "Binary packages are available at:"
echo "  http://localhost/binpkgs/stable/"
echo "  http://localhost/binpkgs/testing/"
