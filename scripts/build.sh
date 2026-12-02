#!/usr/bin/env bash
set -Eeuo pipefail

section() { printf '\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n%s\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n' "$1"; }
step() { printf '\n  [%s] %s\n' "$1" "$2"; }
ok() { printf '  ✓ %s\n' "$1"; }
fail() { printf '  ✗ %s\n' "$1" >&2; }

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SOURCE_DIR=${SOURCE_DIR:-""}
OUTPUT_DIR=${OUTPUT_DIR:-"$ROOT_DIR/dist"}
mkdir -p "$OUTPUT_DIR"
COUNTER_FILE="$OUTPUT_DIR/build-counter.txt"
LATEST_FILE="$OUTPUT_DIR/latest-build.txt"
VERSION=${VERSION:-""}

if [[ -z "$VERSION" ]]; then
  CURRENT=0
  [[ -f "$COUNTER_FILE" ]] && CURRENT=$(cat "$COUNTER_FILE")
  [[ "$CURRENT" =~ ^[0-9]+$ ]] || CURRENT=0
  VERSION=$((10#$CURRENT + 1))
  printf '%s\n' "$VERSION" > "$COUNTER_FILE"
  printf '%s\n' "$VERSION" > "$LATEST_FILE"
else
  [[ "$VERSION" =~ ^[0-9]+$ ]] || {
    echo "Build number must be numeric: $VERSION" >&2
    exit 2
  }
  CURRENT=0
  [[ -f "$COUNTER_FILE" ]] && CURRENT=$(cat "$COUNTER_FILE")
  [[ "$CURRENT" =~ ^[0-9]+$ ]] || CURRENT=0
  if ((10#$VERSION > 10#$CURRENT)); then
    printf '%s\n' "$VERSION" > "$COUNTER_FILE"
  fi
  printf '%s\n' "$VERSION" > "$LATEST_FILE"
fi

ARTIFACT_NAME="interview-react-app-${VERSION}.zip"

section "BUILD $VERSION"

if [[ -z "$SOURCE_DIR" ]]; then
  WORK_DIR=$(mktemp -d)
  trap 'rm -rf "$WORK_DIR"' EXIT
  step "1/7" "Cloning application repository"
  git clone --depth 1 "https://github.com/InvestorFlow-Public/interview-react-app.git" "$WORK_DIR/repository"
  ok "Latest application source cloned"
  SOURCE_DIR="$WORK_DIR/repository/my-app"
fi

[[ -f "$SOURCE_DIR/package.json" ]] || {
  fail "Application source not found"
  exit 1
}
step "2/7" "Installing npm dependencies"
cd "$SOURCE_DIR"

npm ci
ok "Dependencies installed"
step "3/7" "Running tests and type checks"
npm run typecheck
CI=true npm test -- --watchAll=false
ok "Tests and type checks passed"
step "4/7" "Building application"
REACT_APP_BUILD_VERSION="$VERSION" REACT_APP_BUILD_ENVIRONMENT="${ENVIRONMENT:-dev}" npm run build
ok "Application build completed"
step "5/7" "Running static code validation"
echo "  Static code analysis is performed by CodeQL in GitHub Actions"
ok "Static code validation step completed"

TMP_BUILD=$(mktemp -d)
trap 'rm -rf "$TMP_BUILD"' EXIT
step "6/7" "Packaging build $VERSION"
unzip -q "$OUTPUT_DIR/$ARTIFACT_NAME" -d "$TMP_BUILD" 2>/dev/null || true
rm -rf "$TMP_BUILD"/*
cp -R build/. "$TMP_BUILD"/

COMMIT=$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || echo "unknown")
cat > "$TMP_BUILD/build.json" <<EOF
{
  "application": "interview-react-app",
  "version": "$VERSION",
  "environment": "${ENVIRONMENT:-local}",
  "artifact": "$ARTIFACT_NAME",
  "commit": "$COMMIT"
}
EOF

rm -f "$OUTPUT_DIR/$ARTIFACT_NAME" "$OUTPUT_DIR/$ARTIFACT_NAME.sha256"
(cd "$TMP_BUILD" && zip -r "$OUTPUT_DIR/$ARTIFACT_NAME" . >/dev/null)
SHA256=$(shasum -a 256 "$OUTPUT_DIR/$ARTIFACT_NAME" | awk '{print $1}')

python3 - "$TMP_BUILD/build.json" "$SHA256" <<'PY'
import json, sys
path, sha = sys.argv[1:]
with open(path, encoding="utf-8") as handle:
    data = json.load(handle)
data["sha256"] = sha
with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle, indent=2)
PY
rm -f "$OUTPUT_DIR/$ARTIFACT_NAME"
(cd "$TMP_BUILD" && zip -r "$OUTPUT_DIR/$ARTIFACT_NAME" . >/dev/null)
SHA256=$(shasum -a 256 "$OUTPUT_DIR/$ARTIFACT_NAME" | awk '{print $1}')

cat > "$OUTPUT_DIR/build.json" <<EOF
{
  "application": "interview-react-app",
  "version": "$VERSION",
  "environment": "${ENVIRONMENT:-local}",
  "artifact": "$ARTIFACT_NAME",
  "commit": "$COMMIT",
  "sha256": "$SHA256"
}
EOF
printf '%s  %s\n' "$SHA256" "$ARTIFACT_NAME" > "$OUTPUT_DIR/$ARTIFACT_NAME.sha256"
step "7/7" "Publishing numbered artifact"
ok "Artifact: $OUTPUT_DIR/$ARTIFACT_NAME"
ok "SHA-256: $SHA256"
section "BUILD $VERSION COMPLETED SUCCESSFULLY"
