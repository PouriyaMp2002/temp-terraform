#!/usr/bin/env bash
set -euo pipefail
CONTEXT=${1:?Kubernetes context required}
K=(kubectl --context "$CONTEXT" -n application)
LOG=$(mktemp)
PID=""
cleanup() { if [[ -n "$PID" ]]; then kill "$PID" 2>/dev/null || true; wait "$PID" 2>/dev/null || true; fi; rm -f "$LOG"; }
trap cleanup EXIT
check() {
  local service=$1 remote=$2 path=$3 port
  : > "$LOG"
  "${K[@]}" port-forward --address 127.0.0.1 "deployment/$service" ":$remote" > "$LOG" 2>&1 &
  PID=$!
  for i in {1..30}; do
    port=$(sed -n 's/^Forwarding from 127\.0\.0\.1:\([0-9]*\) ->.*/\1/p' "$LOG" | head -1)
    if [[ -n "$port" ]]; then break; fi
    if ! kill -0 "$PID" 2>/dev/null; then cat "$LOG"; return 1; fi
    sleep 1
  done
  [[ -n "$port" ]] || { cat "$LOG"; return 1; }
  curl -fsS --max-time 15 --retry 2 "http://127.0.0.1:$port$path" >/dev/null
  if [[ "$service" == backend ]]; then
    curl -fsS --max-time 15 "http://127.0.0.1:$port/api/products" | jq -e 'type == "array"' >/dev/null
  fi
  kill "$PID" 2>/dev/null || true; wait "$PID" 2>/dev/null || true; PID=""
  echo "PASS: $service $path"
}
check backend 8080 /api/health/ready
check frontend 80 /healthz
