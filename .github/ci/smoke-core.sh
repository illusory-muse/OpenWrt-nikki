#!/bin/bash
# Run the self-compiled aarch64 core under qemu: --version, -t check
# of the sample profile, short run + Clash REST API probe.
# Usage: smoke-core.sh <concord-binary> [sample-config]
set -euo pipefail
BIN=$(readlink -f "${1:?usage: smoke-core.sh <concord-binary>}")
CFG=${2:-$(dirname "$0")/sample-config.yaml}
QEMU=$(command -v qemu-aarch64-static || command -v qemu-aarch64)
echo "qemu: $QEMU"
"$QEMU" "$BIN" --version
WORK=$(mktemp -d)
trap 'kill ${PID:-} 2>/dev/null || true; rm -rf "$WORK"' EXIT
cp "$CFG" "$WORK/config.yaml"
"$QEMU" "$BIN" -t -c "$WORK/config.yaml"
"$QEMU" "$BIN" run -d "$WORK" > "$WORK/core.log" 2>&1 &
PID=$!
for i in $(seq 1 30); do
  if curl -fsS -H "Authorization: Bearer smoke-secret" http://127.0.0.1:19090/version > "$WORK/version.json" 2>/dev/null; then
    break
  fi
  sleep 1
done
cat "$WORK/version.json"
echo
curl -fsS -H "Authorization: Bearer smoke-secret" http://127.0.0.1:19090/proxies > /dev/null
# mixed/redir/tproxy/dns listeners
for port in 17890 17891 17892 11053; do
  (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null || { echo "port $port not listening"; cat "$WORK/core.log"; exit 1; }
  exec 3>&- 3<&- || true
done
kill "$PID"
echo "smoke ok"
