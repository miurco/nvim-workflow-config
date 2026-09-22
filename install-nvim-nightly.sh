#!/bin/sh
# Install or update the Neovim nightly (prerelease) build into ~/nvim-macos.
# ~/nvim-macos/bin is already on PATH via ~/.zshrc.
#
# Usage: install-nvim-nightly.sh        # install or update
#        NVIM_INSTALL_DIR=/x/y install-nvim-nightly.sh
set -eu

INSTALL_DIR="${NVIM_INSTALL_DIR:-$HOME/nvim-macos}"
RELEASE_API="https://api.github.com/repos/neovim/neovim/releases/tags/nightly"

case "$(uname -m)" in
  arm64)  ASSET="nvim-macos-arm64.tar.gz" ;;
  x86_64) ASSET="nvim-macos-x86_64.tar.gz" ;;
  *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;;
esac
URL="https://github.com/neovim/neovim/releases/download/nightly/$ASSET"

# Skip the download when the installed nightly already matches the published one.
# The release body embeds the exact `NVIM v...` line of the published build.
remote=$(curl -fsSL --max-time 10 "$RELEASE_API" | grep -o 'NVIM v[^\\"]*' | head -1 || true)
local_v=$("$INSTALL_DIR/bin/nvim" --version 2>/dev/null | head -1 || true)
if [ -n "$remote" ] && [ "$remote" = "$local_v" ]; then
  echo "already up to date: $local_v"
  exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "downloading $ASSET ..."
curl -fL --max-time 300 -o "$TMP/$ASSET" "$URL"
xattr -c "$TMP/$ASSET" 2>/dev/null || true   # avoid macOS "unknown developer" warning
tar -xzf "$TMP/$ASSET" -C "$TMP"

EXTRACTED="$TMP/${ASSET%.tar.gz}"
[ -x "$EXTRACTED/bin/nvim" ] || { echo "archive layout unexpected" >&2; exit 1; }

# Swap: keep the previous build until the new one is in place, restore it if the
# move fails so a broken run never leaves you without an nvim.
OLD="$INSTALL_DIR.old"
rm -rf "$OLD"
[ -d "$INSTALL_DIR" ] && mv "$INSTALL_DIR" "$OLD"
if ! mv "$EXTRACTED" "$INSTALL_DIR"; then
  [ -d "$OLD" ] && mv "$OLD" "$INSTALL_DIR"
  echo "install failed; previous build restored" >&2
  exit 1
fi
rm -rf "$OLD"

echo "installed: $("$INSTALL_DIR/bin/nvim" --version | head -1)"
