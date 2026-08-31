# Client Setup Guide

Configure your Gentoo laptop to fetch binary packages from the build server.

## Prerequisites

- Gentoo Linux installed and configured
- Internet access for initial Portage tree sync (or existing synced tree)

---

## Step 1: Add Binhost Repository

Edit or create `/etc/portage/binrepos.conf/custom.conf`:

```bash
# Replace with your build server address
sudo tee /etc/portage/binrepos.conf/custom.conf > /dev/null << 'EOF'
# Binary Packages from ARM64 Build Server (x86_64 Target)
[binhost]
location = http://your-build-server-ip:80/binpkgs/stable/
priority = 900
EOF
```

**Notes:**
- `priority`: Lower numbers have higher priority. Default is 1000.
- Set to `900` to prefer binaries from this server over official ones.
- Use `80` if behind Caddy proxy, or the actual port (e.g., `8080`).

---

## Step 2: Configure Cross-Compilation Settings

Edit `/etc/portage/make.conf`:

```bash
# Append these lines to make.conf
sudo tee -a /etc/portage/make.conf > /dev/null << 'EOF'

# ============================================
# Cross-compilation settings for x86_64 target
# ============================================
CHOST="x86_64-pc-linux-gnu-gentoo"
CFLAGS="-march=coffeelake -O2 -pipe -mtune=coffeelake"
CXXFLAGS="${CFLAGS}"
EOF
```

---

## Step 3: Synchronize Portage Tree

```bash
# This will fetch the latest Portage tree from Gentoo mirrors
sudo emerge --sync

# Verify binhost is being used
echo "Current binrepos configuration:"
cat /etc/portage/binrepos.conf/custom.conf
```

---

## Step 4: Build Packages

### Option A: Install a single package

```bash
sudo emerge <package-name>
```

The system will:
1. Check if binary exists in binhost
2. If found, download and install directly
3. If not found, build from source (or use official binaries)

### Option B: Build multiple packages at once

```bash
# Create a list of packages to build
cat > /tmp/packages-to-build.txt << 'EOF'
etest-2.10.0-r1
gcc-14.2.0_p20240726
zlib-1.3.1
EOF

# Build all listed packages
sudo emerge --batch @installed < /tmp/packages-to-build.txt
```

### Option C: Rebuild entire world set

```bash
# First, sync to get latest package versions
sudo emerge --sync

# Then rebuild everything using binaries if available
sudo emerge --depclean --ask || true  # Clean old deps first
sudo emerge @world
```

---

## Step 5: Verify Binary Usage

Check that packages were installed from binaries:

```bash
# View package info (shows source vs binary)
equery <package-name>

# Example output showing binary installation:
# [ebuild  R*  sys-libs/zlib-1.3.1::gentoo USE="zlib -static-libs"
#     installed with binaries from binhost]
```

---

## Troubleshooting

### "Package not found in binhost"

This is normal for packages that haven't been built yet. The system will fall back to:
1. Official Gentoo binary mirrors
2. Building from source

To build a specific package on the server, run:
```bash
docker compose exec gentoo-binsh /entrypoint/rebuild-all.sh <package-name>
```

### "CHOST mismatch" errors

If you see CHOST-related errors, ensure your make.conf has the correct settings (Step 2).

### Slow downloads

- Check your network connection
- Verify binhost is accessible: `curl http://your-server/binpkgs/`
- Consider increasing priority if multiple servers are available

---

## Advanced Configuration

### Custom USE flags for client

If you need specific USE flags, add them to make.conf:

```bash
USE="<your-custom-use-flags>"
```

Note: This affects all packages built from source on the server.

### Multiple binhost entries

For redundancy, add multiple locations:

```conf
[binhost-primary]
location = http://primary-server/binpkgs/stable/
priority = 900

[binhost-secondary] 
location = http://secondary-server/binpkgs/stable/
priority = 950
```

---

## Performance Tips

1. **Enable parallel downloads** (default in modern Gentoo)
2. **Use `--batch` flag** for faster installations
3. **Clean old packages**: `sudo emerge --depclean --ask`
4. **Monitor build server health** - ensure it has sufficient disk space and memory

---

## Verification Checklist

- [ ] `/etc/portage/binrepos.conf/custom.conf` contains binhost entry
- [ ] `/etc/portage/make.conf` has correct CHOST and CFLAGS
- [ ] `emerge --sync` completes without errors
- [ ] First package install uses binaries from server
- [ ] Network connectivity to build server is stable
