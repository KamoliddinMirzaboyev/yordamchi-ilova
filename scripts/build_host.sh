#!/usr/bin/env bash
# Builds libtinyasr.so for the dev machine (used by the Dart FFI tests).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$HOME/.cargo/env" 2>/dev/null || true
cd "$root/native/third_party/tinyasr"
cargo rustc --release --features c-api --crate-type cdylib
mkdir -p "$root/native/build/host"
cp target/release/libtinyasr.so "$root/native/build/host/"
echo "native/build/host/libtinyasr.so"
