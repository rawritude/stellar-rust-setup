#!/usr/bin/env bash
# Stellar/Soroban Rust Development Environment — Setup Verification Script
# This script checks that all required tools and targets are properly installed.

set -euo pipefail

PASS=0
FAIL=0
MIN_RUST_MAJOR=1
MIN_RUST_MINOR=84

pass() { echo "  ✅ $1"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ $1"; FAIL=$((FAIL + 1)); }

echo "=== Stellar Rust Setup Verification ==="
echo ""

# 1. Check rustc
echo "1. Checking Rust compiler..."
if command -v rustc &>/dev/null; then
    RUST_VERSION=$(rustc --version | grep -oP '\d+\.\d+\.\d+')
    RUST_MAJOR=$(echo "$RUST_VERSION" | cut -d. -f1)
    RUST_MINOR=$(echo "$RUST_VERSION" | cut -d. -f2)
    if [ "$RUST_MAJOR" -gt "$MIN_RUST_MAJOR" ] || { [ "$RUST_MAJOR" -eq "$MIN_RUST_MAJOR" ] && [ "$RUST_MINOR" -ge "$MIN_RUST_MINOR" ]; }; then
        pass "rustc $RUST_VERSION (>= $MIN_RUST_MAJOR.$MIN_RUST_MINOR.0)"
    else
        fail "rustc $RUST_VERSION is below minimum $MIN_RUST_MAJOR.$MIN_RUST_MINOR.0 — run: rustup update stable"
    fi
else
    fail "rustc not found — install via: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
fi

# 2. Check cargo
echo "2. Checking Cargo..."
if command -v cargo &>/dev/null; then
    pass "cargo $(cargo --version | grep -oP '\d+\.\d+\.\d+')"
else
    fail "cargo not found"
fi

# 3. Check wasm target
echo "3. Checking wasm32v1-none target..."
if rustup target list --installed 2>/dev/null | grep -q "wasm32v1-none"; then
    pass "wasm32v1-none target installed"
else
    fail "wasm32v1-none target missing — run: rustup target add wasm32v1-none"
fi

# 4. Check components
echo "4. Checking Rust components..."
for component in rustfmt clippy rust-src; do
    if rustup component list --installed 2>/dev/null | grep -q "$component"; then
        pass "$component installed"
    else
        fail "$component missing — run: rustup component add $component"
    fi
done

# 5. Check stellar-cli
echo "5. Checking Stellar CLI..."
if command -v stellar &>/dev/null; then
    STELLAR_VERSION=$(stellar --version | head -1)
    pass "$STELLAR_VERSION"
else
    fail "stellar-cli not found — install via: cargo install --locked stellar-cli"
fi

# 6. Check system dependencies (Linux only)
if [[ "$(uname)" == "Linux" ]]; then
    echo "6. Checking Linux system dependencies..."
    for pkg in libdbus-1-dev pkg-config libudev-dev; do
        if dpkg -s "$pkg" &>/dev/null 2>&1; then
            pass "$pkg installed"
        else
            fail "$pkg missing — run: sudo apt install -y $pkg"
        fi
    done
fi

# 7. Functional test: init, test, build
echo "7. Running functional test (init → test → build)..."
TMPDIR=$(mktemp -d)
trap "rm -rf $TMPDIR" EXIT

if stellar contract init "$TMPDIR/verify-project" &>/dev/null; then
    pass "stellar contract init succeeded"
else
    fail "stellar contract init failed"
fi

if (cd "$TMPDIR/verify-project" && cargo test 2>&1 | grep -q "test result: ok"); then
    pass "cargo test passed"
else
    fail "cargo test failed"
fi

if (cd "$TMPDIR/verify-project" && stellar contract build 2>&1 | grep -q "Build Complete"); then
    pass "stellar contract build succeeded"
else
    fail "stellar contract build failed"
fi

# Summary
echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
if [ "$FAIL" -eq 0 ]; then
    echo "🎉 Your Stellar/Soroban Rust development environment is fully set up!"
    exit 0
else
    echo "⚠️  Some checks failed. See above for fix instructions."
    exit 1
fi
