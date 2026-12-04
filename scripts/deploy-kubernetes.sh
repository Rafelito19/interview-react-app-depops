#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ENVIRONMENT=${ENVIRONMENT:-${1:-}}
BUILD_NUMBER=${BUILD_NUMBER:-${2:-}}
REGISTRY=${REGISTRY:-"acrinterview.azurecr.io"}

case "$ENVIRONMENT" in dev|qa|stg|prd) ;; *) echo "Invalid environment: $ENVIRONMENT" >&2; exit 2;; esac
[[ "$BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]] || { echo "A positive numeric BUILD_NUMBER is required" >&2; exit 2; }

section() { printf '\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n%s\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n' "$1"; }
step() { printf '\n  [%s] %s\n' "$1" "$2"; }
ok() { printf '  ✓ %s\n' "$1"; }

section "KUBERNETES DEPLOYMENT"
step "1/4" "Using immutable image build $BUILD_NUMBER"
IMAGE="$REGISTRY/interview-react-app:$BUILD_NUMBER"
ok "Image: $IMAGE"

step "2/4" "Rendering the Kubernetes manifest"
OUTPUT_DIR="$ROOT_DIR/dist/kubernetes/$ENVIRONMENT"
mkdir -p "$OUTPUT_DIR"
IMAGE="$IMAGE" python3 - "$ROOT_DIR/kubernetes/deployment.yaml" "$OUTPUT_DIR/deployment.yaml" <<'PY'
import os, sys
source, destination = sys.argv[1:]
text = open(source, encoding="utf-8").read()
text = text.replace("acr-interview.azurecr.io/interview-react-app:BUILD_NUMBER", os.environ["IMAGE"])
with open(destination, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
cp "$ROOT_DIR/kubernetes/service.yaml" "$OUTPUT_DIR/service.yaml"
cp "$ROOT_DIR/kubernetes/hpa.yaml" "$OUTPUT_DIR/hpa.yaml"
ok "Rendered manifests: $OUTPUT_DIR"

step "3/4" "Azure cluster connection is not configured"
ok "No live Kubernetes resources are created in this local demo"

step "4/4" "Manifest promotion complete"
ok "Environment: $ENVIRONMENT"
ok "Build: $BUILD_NUMBER"
