# Stellar (Soroban) Smart Contract Development — Rust Setup Guide

> **Verified on:** April 5, 2026 | **stellar-cli v25.2.0** | **Rust 1.94.1 stable** | **soroban-sdk v25**
>
> All instructions below were tested end-to-end: install → init → test → build.

---

## Table of Contents

- [Rust Version — Which Version Should I Use?](#rust-version--which-version-should-i-use)
- [Step-by-Step Setup](#step-by-step-setup)
- [Verify Your Setup](#verify-your-setup)
- [Best Practices](#best-practices)
- [Official Documentation Links](#official-documentation-links)

---

## Rust Version — Which Version Should I Use?

> **Q: "Hi, can anyone tell me if I should use the latest version of Rust to deploy or any specific previous versions? Thanks"**

**A: Use the latest Rust stable release.** There is no need to pin a specific previous version.

The official Stellar/Soroban repositories (`stellar-cli`, `soroban-examples`) all use `channel = "stable"` in their `rust-toolchain.toml` — they track the latest stable release, not a pinned version.

The only hard requirement is **Rust stable ≥ 1.84.0**, because the `wasm32v1-none` compilation target (required for Soroban contracts) was introduced in that version.

**Source:** The [`rust-toolchain.toml` in stellar-cli](https://github.com/stellar/stellar-cli/blob/main/rust-toolchain.toml) and [`rust-toolchain.toml` in soroban-examples`](https://github.com/stellar/soroban-examples/blob/main/rust-toolchain.toml) both specify `channel = "stable"` with no pinned version number.

**To update:**
```bash
rustup update stable
rustc --version   # Must be ≥ 1.84.0
```

---

## Step-by-Step Setup

### 1. Install Rust via rustup

If you don't have Rust installed yet:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
```

> Reference: [Official Stellar Setup Docs](https://developers.stellar.org/docs/build/smart-contracts/getting-started/setup)

### 2. Add the Wasm Target

Soroban contracts compile to WebAssembly. You need the `wasm32v1-none` target:

```bash
rustup target add wasm32v1-none
```

> **Important:** This is `wasm32v1-none`, NOT the older `wasm32-unknown-unknown` target used by other Rust/Wasm ecosystems. Soroban specifically requires `wasm32v1-none`.

### 3. Add Required Components

```bash
rustup component add rustfmt clippy rust-src
```

`rust-src` is required for building the core library for the wasm target.

### 4. Install System Dependencies (Linux only)

On Ubuntu/Debian:
```bash
sudo apt install -y libdbus-1-dev pkg-config libudev-dev
```

On Fedora:
```bash
sudo dnf install -y dbus-devel pkgconf-pkg-config systemd-devel
```

macOS and Windows do not require these.

### 5. Install the Stellar CLI

Pick one method:

| Method | Command |
|---|---|
| **Install script (recommended)** | `curl -fsSL https://github.com/stellar/stellar-cli/raw/main/install.sh \| sh` |
| **Install script + all deps** | `curl -fsSL https://github.com/stellar/stellar-cli/raw/main/install.sh \| sh -s -- --install-deps` |
| **Homebrew (macOS)** | `brew install stellar-cli` |
| **Cargo** | `cargo install --locked stellar-cli@25.2.0` |
| **Windows winget** | `winget install --id Stellar.StellarCLI --version 25.2.0` |

> Using `--install-deps` with the install script also sets up Rust, the wasm target, and Linux system dependencies automatically.
>
> Reference: [stellar-cli GitHub README](https://github.com/stellar/stellar-cli)

### 6. Add `rust-toolchain.toml` to Your Project

Include this file in your project root so that anyone cloning the repo gets the correct toolchain automatically:

```toml
[toolchain]
channel = "stable"
targets = ["wasm32v1-none"]
components = ["rustc", "cargo", "rustfmt", "clippy", "rust-src"]
```

This matches the configuration used by the official Stellar repositories.

---

## Verify Your Setup

Run these commands to confirm everything is working:

```bash
# Check versions
rustc --version          # Should be ≥ 1.84.0
stellar --version        # Should show stellar 25.x.x

# Check wasm target is installed
rustup target list --installed | grep wasm32v1-none

# Create a test project
stellar contract init my-test-project
cd my-test-project

# Run tests
cargo test

# Build the WASM contract
stellar contract build
```

**Expected results:**
- `cargo test` → `test result: ok. 1 passed`
- `stellar contract build` → `Build Complete` with a `.wasm` file under 1KB

---

## Best Practices

### Project Structure

Use `stellar contract init` to generate the standard workspace layout:

```
my-project/
├── Cargo.toml              # Workspace root
├── rust-toolchain.toml     # Toolchain config
└── contracts/
    └── my-contract/
        ├── Cargo.toml
        └── src/
            ├── lib.rs
            └── test.rs
```

### Cargo.toml — Release Profile for Small Contracts

Soroban enforces a **64KB contract size limit**. Always include this in your workspace `Cargo.toml`:

```toml
[profile.release]
opt-level = "z"         # Optimize for size
overflow-checks = true  # Keep overflow checks for safety
debug = 0
strip = "symbols"       # Strip debug symbols
panic = "abort"         # Abort on panic (smaller than unwind)
codegen-units = 1       # Better optimization, slower compile
lto = true              # Link-time optimization
```

> Reference: [Soroban Examples Cargo.toml](https://github.com/stellar/soroban-examples/blob/main/Cargo.toml)

### Contract Crate Configuration

Each contract crate must specify `cdylib` output:

```toml
[lib]
crate-type = ["lib", "cdylib"]
doctest = false

[dependencies]
soroban-sdk = { workspace = true }

[dev-dependencies]
soroban-sdk = { workspace = true, features = ["testutils"] }
```

### Test-Driven Development

The `soroban-sdk` provides a full test environment via `Env::default()`. Write tests alongside your contracts:

```rust
#![cfg(test)]
use super::*;
use soroban_sdk::{vec, Env, String};

#[test]
fn test_hello() {
    let env = Env::default();
    let contract_id = env.register(Contract, ());
    let client = ContractClient::new(&env, &contract_id);

    let result = client.hello(&String::from_str(&env, "World"));
    assert_eq!(
        result,
        vec![
            &env,
            String::from_str(&env, "Hello"),
            String::from_str(&env, "World"),
        ]
    );
}
```

Run with `cargo test`. No blockchain node or network connection needed — the SDK simulates the Soroban runtime locally.

### Logging During Development

Use the `release-with-logs` profile for debugging:

```toml
[profile.release-with-logs]
inherits = "release"
debug-assertions = true
```

Then build with: `stellar contract build --profile release-with-logs`

### Editor Setup

Use **VS Code** with:
- [Rust Analyzer](https://marketplace.visualstudio.com/items?itemName=rust-lang.rust-analyzer) — for code intelligence
- [CodeLLDB](https://marketplace.visualstudio.com/items?itemName=vadimcn.vscode-lldb) — for debugging

---

## Official Documentation Links

| Resource | URL |
|---|---|
| **Getting Started Setup** | https://developers.stellar.org/docs/build/smart-contracts/getting-started/setup |
| **Hello World Tutorial** | https://developers.stellar.org/docs/build/smart-contracts/getting-started/hello-world |
| **Smart Contracts Overview** | https://developers.stellar.org/docs/build/smart-contracts/overview |
| **Soroban Examples Repository** | https://github.com/stellar/soroban-examples |
| **Stellar CLI Repository** | https://github.com/stellar/stellar-cli |
| **Stellar CLI Releases** | https://github.com/stellar/stellar-cli/releases |
| **Rust Toolchain Config (stellar-cli)** | https://github.com/stellar/stellar-cli/blob/main/rust-toolchain.toml |
| **Rust Toolchain Config (soroban-examples)** | https://github.com/stellar/soroban-examples/blob/main/rust-toolchain.toml |

---

## Does the Official Stellar Documentation Reflect Proper Instructions?

**Yes, with one important note.** The official docs at [developers.stellar.org/docs/build/smart-contracts/getting-started/setup](https://developers.stellar.org/docs/build/smart-contracts/getting-started/setup) correctly document:

- ✅ Using the latest Rust stable (not a pinned version)
- ✅ The `wasm32v1-none` target (not the older `wasm32-unknown-unknown`)
- ✅ The `stellar-cli` name (the old `soroban-cli` has been consolidated)
- ✅ The minimum Rust version requirement of 1.84.0
- ✅ System dependencies for Linux (`libdbus-1-dev`, `pkg-config`, `libudev-dev`)
- ✅ The `--install-deps` flag for the install script

The older `soroban.stellar.org` URLs redirect properly to `developers.stellar.org`. If you're following a tutorial that references `soroban-cli` or `wasm32-unknown-unknown`, it is outdated — use `stellar-cli` and `wasm32v1-none` instead.
