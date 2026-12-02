#!/bin/bash
# Build binwalk v3 (Rust) into ~/.cargo/bin
set -e
cargo install --locked binwalk 2>&1 | tail -3
~/.cargo/bin/binwalk --version 2>/dev/null || ~/.cargo/bin/binwalk -h | head -2
