#!/usr/bin/env bash
# The random sync test (app/test_sync/random_sync_test.dart): pretend devices
# against the real server code, on this computer only. Starts its own local
# server with an empty temporary folder, and stops it at the end.
#
#   scripts/random_sync_test.sh [RUNS] [FIRST_SEED]
#
# RUNS (default 100) are split over JOBS processes (default 4). Without a
# seed it starts from a new one each time. A failed run prints its seed.
set -euo pipefail
cd "$(dirname "$0")/.."

runs=${1:-100}
seed=${2:-$((RANDOM * 32768 + RANDOM))}
jobs=${JOBS:-4}
port=${PORT:-8797}
((jobs > runs)) && jobs=$runs

if curl -s -m 2 -o /dev/null "http://localhost:$port/v1/health"; then
  echo "Something already answers on port $port; set PORT to another one." >&2
  exit 1
fi

# On disk: every pretend account takes about 1 MB, and /tmp is often memory.
work=$(mktemp -d /var/tmp/leccheck-sync.XXXXXX)
server=
tests=()
stop() {
  for pid in "${tests[@]}"; do kill "$pid" 2>/dev/null || true; done
  # The server is its own process group: npx, wrangler and workerd.
  if [[ -n $server ]]; then
    kill -- "-$server" 2>/dev/null || true
    wait "$server" 2>/dev/null || true
  fi
  rm -rf "$work"
}
trap stop EXIT
trap 'exit 130' INT TERM

setsid bash -c 'cd server && exec npx wrangler dev --port "$1" --persist-to "$2" \
  --var DEV_AUTH:1 --var JWT_SECRET:random-sync-test-0123456789abcdef0123 \
  --log-level warn' _ "$port" "$work/state" >"$work/server.log" 2>&1 </dev/null &
server=$!
for _ in $(seq 60); do
  curl -s -m 2 -o /dev/null "http://localhost:$port/v1/health" && break
  kill -0 "$server" 2>/dev/null || break
  sleep 0.5
done
if ! curl -sf -m 2 -o /dev/null "http://localhost:$port/v1/health"; then
  echo "The local server didn't start:" >&2
  tail -20 "$work/server.log" >&2
  exit 1
fi

echo "$runs runs, seeds $seed to $((seed + runs - 1)), $jobs at a time"
cd app
first=$seed
for ((i = 0; i < jobs; i++)); do
  count=$((runs / jobs + (i < runs % jobs ? 1 : 0)))
  SYNC_RUNS=$count SYNC_SEED=$first flutter test test_sync/random_sync_test.dart \
    --reporter expanded --dart-define="API_BASE_URL=http://localhost:$port" \
    >"$work/$i.log" 2>&1 &
  tests+=($!)
  first=$((first + count))
done
result=0
for i in "${!tests[@]}"; do
  wait "${tests[$i]}" || result=1
  # Without Flutter's own progress lines ("00:04 +0: …").
  grep -vE '^[0-9]+:[0-9]+ |^$' "$work/$i.log" || true
done
tests=()
if ((result)); then
  if ! curl -s -m 5 -o /dev/null "http://localhost:$port/v1/health"; then
    echo "The local server stopped on the way; the end of its log:"
    tail -20 "$work/server.log"
  fi
  echo "FAILED"
else
  echo "All $runs runs passed"
fi
exit $result
