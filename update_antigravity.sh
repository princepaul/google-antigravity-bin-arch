#!/usr/bin/env bash

# This script updates the PKGBUILD for google-antigravity-bin based on the latest version available in the Debian repository.
# It fetches the Debian Packages metadata, extracts the latest version, and updates the PKGBUILD accordingly.
# It also prompts the user to install or upgrade if a newer version is available.
# Usage: ./update_antigravity.sh
# Note: This script assumes the Debian repository structure and may need adjustments if the repository layout changes.
# Make sure to have the necessary permissions to run this script and to install packages on your system.
# Dependencies: curl, makepkg, pacman, vercmp
# Author: Prince Paul
# License: MIT
# Version: 1.0.0
# Changelog: Initial version - Fetches latest version from Debian and updates PKGBUILD accordingly.
# Disclaimer: Use at your own risk. Always review the changes before applying them to your system.

set -euo pipefail

# ---------------- Configuration ----------------

BASE_URL="https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev"
DIST_PATH="dists/antigravity-debian/main/binary-amd64/Packages"
PKGBUILD_FILE="PKGBUILD"
ANTIGRAVITY_PKG_NAME="google-antigravity-bin"
PACKAGE_URL="http://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/dists/antigravity-debian/main/binary-amd64/Packages"

# ---------------- Helper Functions ----------------

log() {
    echo "[INFO] $(date +'%T') - $1"
}

error_exit() {
    echo "[ERROR] $(date +'%T') - $1" >&2
    exit 1
}

check_command() {
    command -v "$1" >/dev/null 2>&1 \
        || error_exit "Required command '$1' not found."
}

get_installed_version() {
    if pacman -Q "$ANTIGRAVITY_PKG_NAME" &>/dev/null; then
        pacman -Q "$ANTIGRAVITY_PKG_NAME" | awk '{print $2}'
    else
        echo ""
    fi
}

fetch_latest_debian_metadata() {
    log "Fetching Debian Packages metadata..."

    PACKAGES_CONTENT=$(curl -s "${BASE_URL}/${DIST_PATH}")

    # Extract all blocks for antigravity
    echo "${PACKAGES_CONTENT}" | awk '
        $1=="Package:" && $2=="antigravity" {
            block=""
            capture=1
        }
        capture {
            block = block $0 "\n"
        }
        capture && NF==0 {
            print block
            capture=0
        }
        END {
            if (capture) {
                print block
            }
        }
    ' > /tmp/antigravity_blocks.txt

    if [[ ! -s /tmp/antigravity_blocks.txt ]]; then
        error_exit "No antigravity blocks found."
    fi

    # Extract versions and determine highest
    LATEST_VERSION=$(awk '/^Version:/ {print $2}' \
        /tmp/antigravity_blocks.txt | sort -V | tail -n1)

    log "Detected latest version: $LATEST_VERSION"

    # Extract matching block
    PACKAGE_BLOCK=$(awk -v ver="$LATEST_VERSION" '
        $1=="Version:" && $2==ver {found=1}
        found {print}
        found && NF==0 {exit}
    ' /tmp/antigravity_blocks.txt)

    VERSION=$(echo "$PACKAGE_BLOCK" | awk '/^Version:/ {print $2}')
    FILENAME=$(echo "$PACKAGE_BLOCK" | awk '/^Filename:/ {print $2}')
    SHA256=$(echo "$PACKAGE_BLOCK" | awk '/^SHA256:/ {print $2}')

    if [[ -z "$VERSION" || -z "$FILENAME" || -z "$SHA256" ]]; then
        error_exit "Failed to extract metadata block."
    fi

    ARCH_VERSION=${VERSION/-/_}

    rm -f /tmp/antigravity_blocks.txt

    log "Latest Debian version: $VERSION"
}

update_pkgbuild() {
    log "Updating PKGBUILD..."

    sed -i "s/^pkgver=.*/pkgver=${ARCH_VERSION%%_*}/" \
        "$PKGBUILD_FILE"

    sed -i \
        "s|${BASE_URL}/pool/antigravity-debian/antigravity_.*_amd64_.*\.deb|${BASE_URL}/${FILENAME}|" \
        "$PKGBUILD_FILE"

    sed -i \
        "0,/sha256sums=('.*'/s|sha256sums=('.*'|sha256sums=('${SHA256}'|" \
        "$PKGBUILD_FILE"

    log "PKGBUILD updated."
}

# ---------------- Main ----------------

main() {
    log "Starting Debian-driven Antigravity installer..."

    check_command curl
    check_command makepkg
    check_command pacman
    check_command vercmp

    [[ -f "$PKGBUILD_FILE" ]] \
        || error_exit "PKGBUILD not found."

    fetch_latest_debian_metadata
    update_pkgbuild

    TARGET_VERSION="${ARCH_VERSION%%_*}-1"
    INSTALLED_VERSION=$(get_installed_version)

    log "Latest available version: $TARGET_VERSION"

    if [[ -z "$INSTALLED_VERSION" ]]; then
        log "Package not installed."
        printf "Install %s version %s? (Y/n): " \
            "$ANTIGRAVITY_PKG_NAME" "$TARGET_VERSION" >&2
        read -r choice </dev/tty
        [[ "$choice" =~ ^[Nn]$ ]] && exit 0

    else
        log "Currently installed version: $INSTALLED_VERSION"

        cmp=$(vercmp "$INSTALLED_VERSION" "$TARGET_VERSION")

        if [[ "$cmp" -eq 0 ]]; then
            printf "%s %s is already installed. Reinstall? (y/N): " \
                "$ANTIGRAVITY_PKG_NAME" "$TARGET_VERSION" >&2
            read -r choice </dev/tty
            [[ ! "$choice" =~ ^[Yy]$ ]] && exit 0

        elif [[ "$cmp" -lt 0 ]]; then
            printf "Upgrade to %s? (Y/n): " \
                "$TARGET_VERSION" >&2
            read -r choice </dev/tty
            [[ "$choice" =~ ^[Nn]$ ]] && exit 0

        else
            printf "Installed version is newer. Downgrade to %s? (y/N): " \
                "$TARGET_VERSION" >&2
            read -r choice </dev/tty
            [[ ! "$choice" =~ ^[Yy]$ ]] && exit 0
        fi
    fi

    log "Building and installing..."

    if ! makepkg -si --needed </dev/tty; then
        error_exit "Build failed."
    fi

    log "Installation successful!"
}

main
