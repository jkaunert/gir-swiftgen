#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
image="${SWIFT_DOCKER_IMAGE:-swift:6.0-jammy}"

docker run --rm \
  -v "$repo_root:/workspace" \
  -w /workspace \
  "$image" \
  bash -lc '
    set -euo pipefail
    export DEBIAN_FRONTEND=noninteractive
    export SWIFT_BUILD_PATH=/tmp/gir-swiftgen-docker-build
    apt-get update
    apt-get install -y pkg-config libgdk-pixbuf-2.0-dev python3
    swift test --build-path "$SWIFT_BUILD_PATH"
    scripts/inspect-gdkpixbuf-import.sh
  '
