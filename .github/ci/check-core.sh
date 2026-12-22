#!/bin/bash
# Static checks on the self-compiled core: aarch64, statically
# linked, no dynamic dependencies. No execution, no apt, no qemu;
# running it is verified on a real router.
set -euo pipefail
BIN=${1:?usage: check-core.sh <concord-binary>}
file "$BIN"
readelf -h "$BIN" | grep -E 'Class:|Machine:|Type:'
readelf -h "$BIN" | grep -q 'Machine:.*AArch64'
if readelf -d "$BIN" 2>/dev/null | grep -q 'NEEDED'; then
  echo "error: core has dynamic dependencies" >&2
  readelf -d "$BIN" | grep NEEDED >&2
  exit 1
fi
if readelf -l "$BIN" | grep -q 'INTERP'; then
  echo "error: core has a dynamic interpreter" >&2
  exit 1
fi
ls -l "$BIN"
sha256sum "$BIN"
echo "static check ok"
