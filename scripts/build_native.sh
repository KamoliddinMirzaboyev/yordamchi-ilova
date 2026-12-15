#!/usr/bin/env bash
# Builds libtinyasr.so for Android (arm64-v8a for phones, x86_64 for the emulator)
# into app/android/app/src/main/jniLibs. Needs rustup, cargo-ndk and the Android NDK.
#
# Why no wrapper crate: TinyASR already exports a C API behind the `c-api` feature;
# we only ask cargo to emit a shared library (its Cargo.toml lists rlib+staticlib).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$HOME/.cargo/env" 2>/dev/null || true
export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-$(ls -d "$HOME"/Android/Sdk/ndk/* | sort -V | tail -1)}"
cd "$root/native/third_party/tinyasr"
cargo ndk -t arm64-v8a -t x86_64 -P 26 \
  -o "$root/app/android/app/src/main/jniLibs" \
  rustc --release --features c-api --crate-type cdylib
echo "Built into app/android/app/src/main/jniLibs"
