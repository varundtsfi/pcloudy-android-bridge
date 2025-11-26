#!/bin/bash
set -e

echo "=========================================="
echo " Installing pcloudy-android-bridge "
echo "=========================================="

# Clone the repository if not present
if [ ! -d "pcloudy-android-bridge" ]; then
    echo "Cloning GitHub repository..."
    git clone https://github.com/varundtsfi/pcloudy-android-bridge.git
else
    echo "Repository exists. Skipping clone."
fi

cd pcloudy-android-bridge || { echo "ERROR: Directory not found"; exit 1; }

echo "=========================================="
echo " Installing Rust (rustup) "
echo "=========================================="

# Install Rust silently
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

echo "Configuring shell environment..."
source "$HOME/.cargo/env"

echo "Rust Versions:"
cargo --version
rustc --version

echo "=========================================="
echo " Building the project "
echo "=========================================="

BUILD_LOG=$(mktemp)
cargo build --release | tee "$BUILD_LOG"

echo "Checking important compile logs..."
grep -q "Compiling uuid" "$BUILD_LOG" && echo "✔ uuid compiled" || echo "✘ uuid missing!"
grep -q "Compiling tokio-util" "$BUILD_LOG" && echo "✔ tokio-util compiled" || echo "✘ tokio-util missing!"
grep -q "Compiling pcloudy-cli" "$BUILD_LOG" && echo "✔ pcloudy-cli compiled" || echo "✘ pcloudy-cli missing!"
grep -q "Finished \`release\` profile" "$BUILD_LOG" && echo "✔ Release build finished" || echo "✘ Release build not completed!"

echo "=========================================="
echo " Testing local binary "
echo "=========================================="

LOCAL_BIN="./target/release/pcloudy-android-bridge"

if [ -f "$LOCAL_BIN" ]; then
    echo "✔ Local binary built successfully"
else
    echo "✘ ERROR: binary not found!"
    exit 1
fi

$LOCAL_BIN -V

echo "=========================================="
echo " Installing globally (cargo install --path .) "
echo "=========================================="

INSTALL_LOG=$(mktemp)
cargo install --path . 2>&1 | tee "$INSTALL_LOG"

# Extract the cargo "Installing /path/to/bin" line safely
INSTALL_PATH=$(grep -Eo "Installing\s+/[^ ]+" "$INSTALL_LOG" | awk '{print $2}')

echo "Detected install path: $INSTALL_PATH"

if [ -z "$INSTALL_PATH" ]; then
    echo "✘ ERROR: Could not detect install path from cargo logs"
    echo "Log excerpt:"
    grep "Installing" "$INSTALL_LOG" || true
    exit 1
fi

if [ ! -f "$INSTALL_PATH" ]; then
    echo "✘ ERROR: Installed binary not found at $INSTALL_PATH"
    exit 1
fi

echo "=========================================="
echo " Copying binary to /usr/local/bin "
echo "=========================================="

sudo cp "$INSTALL_PATH" /usr/local/bin/pcloudy-android-bridge
sudo chmod +x /usr/local/bin/pcloudy-android-bridge

echo "=========================================="
echo " Verifying global installation "
echo "=========================================="

if command -v pcloudy-android-bridge >/dev/null 2>&1; then
    echo "Binary location:"
    whereis pcloudy-android-bridge
else
    echo "✘ ERROR: pcloudy-android-bridge not found in PATH"
    exit 1
fi

echo "Version check:"
pcloudy-android-bridge -V

echo "=========================================="
echo " Installation Completed Successfully "
echo "=========================================="

export ADB_SERVER_SOCKET=tcp:localhost:15037
. "$HOME/.cargo/env"
