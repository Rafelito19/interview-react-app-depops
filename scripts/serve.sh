#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
DIST_DIR=${DIST_DIR:-"$ROOT_DIR/dist"}
ENVIRONMENT=${ENVIRONMENT:-dev}

case "$ENVIRONMENT" in
  dev) DEFAULT_PORT=3001 ;;
  qa) DEFAULT_PORT=3002 ;;
  stg) DEFAULT_PORT=3003 ;;
  prd) DEFAULT_PORT=3004 ;;
  *) echo "Invalid environment: $ENVIRONMENT" >&2; exit 2 ;;
esac
PORT=${PORT:-$DEFAULT_PORT}
DEPLOY_DIR="$DIST_DIR/deployments/$ENVIRONMENT"

[[ -f "$DEPLOY_DIR/deployment.json" ]] || {
  echo "No $ENVIRONMENT deployment found. Promote a build with scripts/deploy.sh first." >&2
  exit 1
}

section() { printf '\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n%s\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n' "$1"; }
ok() { printf '  ✓ %s\n' "$1"; }

section "SERVE $ENVIRONMENT"

ok "Environment deployment found"
ok "Starting http://127.0.0.1:$PORT"

cd "$DEPLOY_DIR"
python3 -m http.server "$PORT" --bind 127.0.0.1

ok "Serving $ENVIRONMENT on http://127.0.0.1:$PORT"
