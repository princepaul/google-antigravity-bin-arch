# Google Antigravity Bin - Arch Linux

This repository provides an Arch Linux PKGBUILD for `google-antigravity-bin`, the Google Antigravity IDE. It repackages the official precompiled Debian binary for use on Arch Linux systems.

## Description

Google Antigravity is an agentic development platform from Google, designed to evolve the IDE into the agent-first era. This package provides a convenient way to install and manage it on Arch Linux.

The `PKGBUILD` in this repository fetches the official `.deb` package from Google's APT repository and repackages it for `pacman`.

## Installation and Usage

This repository includes a helper script, `update_antigravity.sh`, to automatically check for the latest version, update the `PKGBUILD`, and initiate the build and installation process.

To use it, simply run the script:

```bash
./update_antigravity.sh
```

The script will:
1.  Fetch the latest version information from the official Debian repository.
2.  Update the `pkgver` and `sha256sums` in the `PKGBUILD` file.
3.  Prompt you to build and install the package using `makepkg`.

## Manual Installation

If you prefer to build the package manually:

1.  Ensure the `PKGBUILD` is up-to-date (you can run `./update_antigravity.sh` to update it without installing).
2.  Run `makepkg` to build the package:
    ```bash
    makepkg -si
    ```

## Disclaimer

This is an unofficial package. It is maintained by the community and is not officially supported by Google. Use at your own risk.
