#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

CONTAINER="${CONTAINER_NAME:-gracious_margulis}"
IMAGE="${IMAGE_NAME:-demotest:latest}"
HOST_PORT="${HOST_PORT:-8090}"
PAGE_URL="http://localhost:${HOST_PORT}/"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "ERROR: run this from inside the Git repository" >&2
  exit 1
fi

if [[ ! -f app/index.html || ! -f Dockerfile ]]; then
  echo "ERROR: app/index.html or Dockerfile not found in ${REPO_ROOT}" >&2
  exit 1
fi

COMMIT_SHORT="$(git rev-parse --short HEAD)"
BUILD_INFO="${BUILD_INFO:-Build info: local push ${COMMIT_SHORT}}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# Build a temporary context so the working tree is not modified.
cp -r app Dockerfile "$TMP_DIR"/
BUILD_INFO="$BUILD_INFO" python3 .github/scripts/update-build-info.py \
  "$TMP_DIR/app/index.html" "$TMP_DIR/app/index.html"

echo "Building ${IMAGE} with: ${BUILD_INFO}"
docker build -t "$IMAGE" "$TMP_DIR" >/dev/null

echo "Replacing container ${CONTAINER} on port ${HOST_PORT}"
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$CONTAINER" -p "${HOST_PORT}:80" "$IMAGE" >/dev/null

for _ in $(seq 1 30); do
  if curl -fsS "$PAGE_URL" 2>/dev/null | grep -Fq "$BUILD_INFO"; then
    echo "OK: ${CONTAINER} is serving: ${BUILD_INFO}"
    exit 0
  fi
  sleep 1
done

echo "ERROR: ${CONTAINER} did not serve the expected build info" >&2
curl -fsS "$PAGE_URL" 2>/dev/null | grep -A3 -i 'build-info' >&2 || true
exit 1