# Gentoo Cross-Compilation Build Server

ARM64 → x86_64 (Coffee Lake) Binary Package Build Server

## Architecture Overview

```
┌─────────────────┐     ┌──────────────────┐
│   ARM64 Host    │────▶│  Docker Container │
│   (Build Server)│     │  (x86_64 Target) │
└─────────────────┘     └────────┬─────────┘
                                 │
                    ┌────────────┼────────────┐
                    ▼             ▼            ▼
              ┌────────┐   ┌──────────┐  ┌──────────┐
              │ Nginx  │   │ Portage  │  │ Binpkgs  │
              │ :80    │   │ Tree     │  │ Cache    │
              └────┬───┘   └──────────┘  └──────────┘
                   │
                    ▼
              ┌──────────┐
              │ Caddy    │
              │ Reverse  │
              │ Proxy    │
              └──────────┘
```

## Quick Start

### 1. Prepare the Host (ARM64)

```bash
# Install Docker and required tools
docker --version
apt install docker.io docker-compose  # or equivalent for your distro

# Create directories for persistent storage
mkdir -p ~/gentoo-binhost/{portage-tree,binpkgs}
```

### 2. Build and Run the Container

```bash
cd ~/gentoo-binhost
docker compose build
docker compose up -d --build
```

### 3. Verify It's Running

```bash
# Check container status
docker compose ps

# Test web server access
curl http://localhost:8080/binpkgs/
```

## Client Configuration (Gentoo Laptop)

To fetch binary packages from this build server:

### Step 1: Add the Binhost Repository

Edit `/etc/portage/binrepos.conf/custom.conf`:

```bash
cat > /etc/portage/binrepos.conf/custom.conf << 'EOF'
# Binary Packages from ARM64 Build Server (x86_64 Target)
[binhost]
location = http://your-build-server-ip:80/binpkgs/stable/
priority = 900
EOF
```

### Step 2: Configure CHOST and CFLAGS

Edit `/etc/portage/make.conf`:

```bash
cat >> /etc/portage/make.conf << 'EOF'
# Cross-compilation settings for x86_64 target
CHOST="x86_64-pc-linux-gnu-gentoo"
CFLAGS="-march=coffeelake -O2 -pipe -mtune=coffeelake"
CXXFLAGS="${CFLAGS}"
EOF
```

### Step 3: Build Packages on Client

```bash
# Synchronize Portage tree (will fetch from binhost)
emerge --sync

# Install packages using binary packages
emerge <package-name>
```

## Rebuilding Binary Packages

### From the Container

```bash
# Rebuild all packages in world file
docker compose exec gentoo-binhost /entrypoint/rebuild-all.sh --all

# Rebuild specific packages
docker compose exec gentoo-binhost /entrypoint/rebuild-all.sh <package1> <package2>

# Dry run (no actual building)
docker compose exec gentoo-binhost /entrypoint/rebuild-all.sh --dry-run
```

### From Host Machine

```bash
docker compose exec gentoo-binsh /entrypoint/rebuild-all.sh --all
```

## Directory Structure

```
~/gentoo-binhost/
├── Dockerfile          # Container build instructions
├── docker-compose.yml  # Deployment configuration
├── make.conf           # Cross-compilation settings
├── world               # Package list for building
├── rebuild-all.sh      # Automated build script
├── portage-tree/       # Portage tree (mounted read-only)
│   └── gentoo/
└── binpkgs/            # Built binary packages
    ├── stable/
    └── testing/
```

## Caddy Reverse Proxy Configuration

Add to your Caddyfile:

```caddy
docker-hostname.com {
    reverse_proxy localhost:8080
}
```

Or if exposing directly on port 80:

```caddy
docker-hostname.com {
    reverse_proxy gentoo-build-server:80
}
```

## Troubleshooting

### Container won't start
```bash
docker compose logs gentoo-binhost
```

### Portage tree sync issues
```bash
docker compose exec gentoo-binsh emerge --sync
```

### Check available packages
```bash
docker compose exec gentoo-binsh equery list | grep <package>
```

## Performance Notes

- **CFLAGS**: `-march=coffeelake` enables Coffee Lake-specific optimizations
  - AVX2 support (not AVX-512, which has compatibility issues)
  - Optimized instruction scheduling for Skylake architecture
  
- **USE flags**: Includes common desktop and development features
  - Remove `docbook` if you don't need documentation generation
  - Adjust based on your specific use case

## License

This setup is provided as-is for Gentoo Linux users.
