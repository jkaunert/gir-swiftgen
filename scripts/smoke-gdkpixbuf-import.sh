#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_dir="${OUTPUT_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/gir-swiftgen-gdkpixbuf.XXXXXX")}"
swift_package_args=(--package-path "$repo_root")

if [[ -n "${SWIFT_BUILD_PATH:-}" ]]; then
  swift_package_args+=(--build-path "$SWIFT_BUILD_PATH")
fi

swift run "${swift_package_args[@]}" gir-swiftgen system-library \
  --gir "$repo_root/Tests/GIRSwiftGenCoreTests/Fixtures/GdkPixbuf-2.0.gir" \
  --output "$output_dir"

mkdir -p "$output_dir/Sources/GdkPixbufSmoke"
cat > "$output_dir/Sources/GdkPixbufSmoke/main.swift" <<'SWIFT'
import CGdkPixbuf

let saveToBuffer = gdk_pixbuf_save_to_bufferv
_ = saveToBuffer
print("Imported gdk_pixbuf_save_to_bufferv")
SWIFT

python3 - "$output_dir/Package.swift" <<'PY'
from pathlib import Path
import sys

manifest = Path(sys.argv[1])
contents = manifest.read_text()
contents = contents.replace(
'''  products: [
    .library(name: "CGdkPixbuf", targets: ["CGdkPixbuf"]),
  ],''',
'''  products: [
    .library(name: "CGdkPixbuf", targets: ["CGdkPixbuf"]),
    .executable(name: "GdkPixbufSmoke", targets: ["GdkPixbufSmoke"]),
  ],'''
)
contents = contents.replace(
'''    .systemLibrary(
      name: "CGdkPixbuf",
      path: "Sources/CGdkPixbuf",
      pkgConfig: "gdk-pixbuf-2.0"
    ),''',
'''    .systemLibrary(
      name: "CGdkPixbuf",
      path: "Sources/CGdkPixbuf",
      pkgConfig: "gdk-pixbuf-2.0"
    ),
    .executableTarget(
      name: "GdkPixbufSmoke",
      dependencies: ["CGdkPixbuf"]
    ),'''
)
manifest.write_text(contents)
PY

swift run --package-path "$output_dir" GdkPixbufSmoke
