#!/usr/bin/env bash
# image.sh IMAGE   Start Grafana the way a cluster does and check that it can show logs and metrics.
# The publish workflow runs this before it uploads an image. tests/check.sh runs it on your computer.
set -euo pipefail
image=$1 name=grafana-test-$$
trap 'docker rm -f "$name" >/dev/null 2>&1 || true' EXIT
fail() { echo "FAILED: $1" >&2; docker logs --tail 20 "$name" >&2 || true; exit 1; }
eventually() { for _ in $(seq 30); do if "$@"; then return; fi; sleep 1; done; return 1; }

for environment in shared-nonprod shared-prod; do
  # The same limits as in a cluster: no writing outside /data, no special rights, and the memory from k8s/.
  docker run -d --name "$name" -p 127.0.0.1::8080 --user 10001 --read-only --cap-drop ALL \
    --security-opt no-new-privileges --memory 768m --tmpfs /data:mode=1777 \
    -e GF_PATHS_PROVISIONING=/config/$environment "$image" >/dev/null
  address=$(docker port "$name" 8080/tcp)
  healthy() { curl -fs --max-time 5 "http://$address/healthz" >/dev/null; }
  eventually healthy || fail "it did not start"
  get() { curl -fsS --max-time 10 "http://$address/api/$1"; }
  eventually get 'dashboards/uid/overview' >/dev/null || fail "$environment has no overview dashboard"
  sources=$(get datasources | grep -oE '"uid":"[^"]*"' | cut -d'"' -f4)
  [[ -n "$sources" ]] || fail "$environment has no data sources"
  for source in $sources; do
    # There is no Loki or Mimir here, so the reader must say that it cannot connect. A reader that
    # is missing or cannot start says something else.
    answer() { curl -s --max-time 10 "http://$address/api/datasources/uid/$source/health"; }
    unreachable() { answer | grep -qE 'no such host|server misbehaving|lookup (loki|mimir)'; }
    eventually unreachable || fail "the reader for $source does not work: $(answer)"
  done
  docker rm -f "$name" >/dev/null
  echo "ok   $environment: starts, has its dashboard, and reads" $sources
done
