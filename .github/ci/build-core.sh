#!/bin/bash
# Compile the concord core from pinned source for aarch64 musl.
# Usage: build-core.sh <concord-source-dir> <output-binary>
# The same script runs in CI and locally, so what is verified locally
# is what CI builds. EasyTier/Tailscale plugins are not built: no
# --easytier flag anywhere, no Go toolchain is offered to the build
# (GO points at a nonexistent program so the tsnet build script
# refuses and the core builds without the Tailscale library), and
# `cargo xtask dist` is avoided because it requires that library.
set -euo pipefail

SRC=${1:?usage: build-core.sh <concord-source-dir> <output-binary>}
# absolutize: the build cds into the source tree before copying out
OUT=$(readlink -f "${2:?usage: build-core.sh <concord-source-dir> <output-binary>}")
TARGET=aarch64-unknown-linux-musl
MUSL_CROSS_VERSION=20261001
MUSL_CROSS_SHA256=7bf54ef24ecbca3f418e6b74ddc055e3a23b2cbf31ffc0b9a25775189df344ad

# The musl-cross toolchain is cached between runs (CI caches this
# directory); the tarball is hash-checked on first download.
WORK=${MUSL_CROSS_CACHE:-$HOME/.cache/concord-musl-cross}
mkdir -p "$WORK"
if [ ! -x "$WORK/$TARGET/bin/$TARGET-gcc" ]; then
  curl -fsSL --retry 3 -o "$WORK/tools.tar.xz" \
    "https://github.com/cross-tools/musl-cross/releases/download/$MUSL_CROSS_VERSION/$TARGET.tar.xz"
  echo "$MUSL_CROSS_SHA256  $WORK/tools.tar.xz" | sha256sum -c -
  tar -xf "$WORK/tools.tar.xz" -C "$WORK"
  rm -f "$WORK/tools.tar.xz"
fi
export PATH="$WORK/$TARGET/bin:$PATH"

key=${TARGET//-/_}
export "CC_$key=$TARGET-gcc"
export "CXX_$key=$TARGET-g++"
export "AR_$key=$TARGET-ar"
export "BINDGEN_EXTRA_CLANG_ARGS_$key=--sysroot=$WORK/$TARGET/$TARGET/sysroot"
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=$TARGET-gcc
# No plugins: nothing to dlopen, so keep the musl default full-static
# linking (upstream disables crt-static only to load plugin libraries).
export CONCORD_EASYTIER_SHA256=
export GO=concord-no-go-toolchain
unset CONCORD_TSNET_REQUIRED CONCORD_DIST_RELEASE || true

# cd first: concord's rust-toolchain.toml pins the toolchain, and the
# target must be added to that toolchain, not the runner default.
cd "$SRC"
rustup target add "$TARGET"
cargo build --release --locked -p concord-desktop --target "$TARGET" --features jemalloc
mkdir -p "$(dirname "$OUT")"
cp "target/$TARGET/release/concord" "$OUT"
chmod +x "$OUT"
ls -l "$OUT"
file "$OUT" || true
