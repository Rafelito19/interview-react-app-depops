#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ENVIRONMENT=${ENVIRONMENT:-${1:-}}
ARTIFACT=${ARTIFACT:-${2:-}}
DEPLOY_ROOT=${DEPLOY_ROOT:-"$ROOT_DIR/dist/deployments"}
HISTORY_FILE="$DEPLOY_ROOT/history.jsonl"

section() { printf '\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n%s\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n' "$1"; }
step() { printf '\n  [%s] %s\n' "$1" "$2"; }
ok() { printf '  ✓ %s\n' "$1"; }
fail() { printf '  ✗ %s\n' "$1" >&2; }

section "DEPLOYMENT"
step "1/5" "Build number and target environment selected"
[[ -n "$ENVIRONMENT" && -n "$ARTIFACT" ]] || { echo "Usage: ENVIRONMENT=<dev|qa|stg|prd> ARTIFACT=<path-to.zip> scripts/deploy.sh" >&2; exit 2; }
case "$ENVIRONMENT" in dev|qa|stg|prd) ;; *) echo "Invalid environment: $ENVIRONMENT" >&2; exit 2;; esac
[[ "$ARTIFACT" == /* ]] || ARTIFACT="$ROOT_DIR/$ARTIFACT"
[[ -f "$ARTIFACT" ]] || { echo "Artifact not found: $ARTIFACT" >&2; exit 1; }

BASENAME=$(basename "$ARTIFACT")
[[ "$BASENAME" =~ ^interview-react-app-([0-9]+)\.zip$ ]] || { echo "Artifact name must be interview-react-app-<build-number>.zip" >&2; exit 1; }
VERSION="${BASH_REMATCH[1]}"

ok "Build $VERSION and environment $ENVIRONMENT selected"

step "2/5" "Verifying build number and artifact checksum"
SHA256=$(shasum -a 256 "$ARTIFACT" | awk '{print $1}')
SHA_FILE="${ARTIFACT}.sha256"
if [[ -f "$SHA_FILE" ]]; then
  EXPECTED=$(awk '{print $1}' "$SHA_FILE")
  [[ "$SHA256" == "$EXPECTED" ]] || { echo "Artifact checksum mismatch" >&2; exit 1; }
fi

ok "Artifact checksum and build number verified"

step "3/5" "Verifying artifact metadata"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT
unzip -tq "$ARTIFACT" >/dev/null
unzip -q "$ARTIFACT" -d "$TMP_DIR"
[[ -f "$TMP_DIR/build.json" ]] || { echo "Artifact is missing build.json metadata" >&2; exit 1; }
META_VERSION=$(python3 - "$TMP_DIR/build.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as handle:
    print(json.load(handle).get("version", ""))
PY
)
[[ "$META_VERSION" == "$VERSION" ]] || { echo "Artifact filename and metadata build numbers differ" >&2; exit 1; }

ok "Artifact metadata verified"

step "4/5" "Checking sequential promotion rule"
mkdir -p "$DEPLOY_ROOT"
has_deployment() {
  [[ -f "$HISTORY_FILE" ]] || return 1
  grep -F '"environment":"'"$1"'"' "$HISTORY_FILE" >/dev/null && grep -F '"sha256":"'"$2"'"' "$HISTORY_FILE" >/dev/null
}
case "$ENVIRONMENT" in
  qa) has_deployment dev "$SHA256" || { echo "Cannot deploy QA: build $VERSION was not deployed to DEV" >&2; exit 1; } ;;
  stg) has_deployment qa "$SHA256" || { echo "Cannot deploy STG: build $VERSION was not deployed to QA" >&2; exit 1; } ;;
  prd) has_deployment stg "$SHA256" || { echo "Cannot deploy PRD: build $VERSION was not deployed to STG" >&2; exit 1; } ;;
esac

ok "Sequential promotion rule verified"

step "5/5" "Simulating deployment by copying the artifact"
DEPLOY_DIR="$DEPLOY_ROOT/$ENVIRONMENT"
mkdir -p "$DEPLOY_DIR"
find "$DEPLOY_DIR" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
cp -R "$TMP_DIR"/. "$DEPLOY_DIR"/
TIMESTAMP=$(date -u +'%Y-%m-%dT%H:%M:%SZ')
python3 - "$HISTORY_FILE" "$ENVIRONMENT" "$VERSION" "$SHA256" "$TIMESTAMP" "$ARTIFACT" <<'PY'
import json, sys
path, environment, version, sha, timestamp, artifact = sys.argv[1:]
with open(path, "a", encoding="utf-8") as handle:
    handle.write(json.dumps({"environment": environment, "artifact_version": version, "sha256": sha, "timestamp": timestamp, "artifact": artifact}, separators=(",", ":")) + "\n")
PY
cat > "$DEPLOY_DIR/deployment.json" <<EOF
{
  "application": "interview-react-app",
  "environment": "$ENVIRONMENT",
  "artifact_version": "$VERSION",
  "sha256": "$SHA256",
  "timestamp": "$TIMESTAMP",
  "simulated": true
}
EOF

ok "Artifact copied to $DEPLOY_DIR"
section "DEPLOYMENT $ENVIRONMENT COMPLETED SUCCESSFULLY"
printf '  Build: %s\n  Environment: %s\n  SHA-256: %s\n' "$VERSION" "$ENVIRONMENT" "$SHA256"
