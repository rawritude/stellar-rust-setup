# Stellar Rust Setup

Verified Rust development environment setup for [Stellar](https://stellar.org/) blockchain smart contracts using [Soroban](https://developers.stellar.org/docs/build/smart-contracts/overview).

## Quick Start

```bash
# 1. Install Rust (if needed)
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# 2. Add the Soroban wasm target
rustup target add wasm32v1-none

# 3. Install the Stellar CLI
cargo install --locked stellar-cli

# 4. Create and test a project
stellar contract init my-project
cd my-project
cargo test
stellar contract build
```

> **Rust version:** Use the latest stable release (minimum 1.84.0). No pinned version needed. See the [full setup guide](STELLAR_RUST_SETUP.md) for details.

## What's Included

| File | Description |
|---|---|
| [STELLAR_RUST_SETUP.md](STELLAR_RUST_SETUP.md) | Full setup guide with best practices and FAQ |
| [rust-toolchain.toml](rust-toolchain.toml) | Toolchain config matching official Stellar repos |
| [verify-setup.sh](verify-setup.sh) | Verification script (13 checks including a functional build test) |

## Verify Your Setup

```bash
./verify-setup.sh
```

## Official Documentation

- [Getting Started — Setup](https://developers.stellar.org/docs/build/smart-contracts/getting-started/setup)
- [Hello World Tutorial](https://developers.stellar.org/docs/build/smart-contracts/getting-started/hello-world)
- [Smart Contracts Overview](https://developers.stellar.org/docs/build/smart-contracts/overview)
- [Soroban Examples](https://github.com/stellar/soroban-examples)
- [Stellar CLI](https://github.com/stellar/stellar-cli)
- [Stellar Developer Docs](https://developers.stellar.org)
