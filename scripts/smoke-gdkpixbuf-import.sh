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
import GdkPixbuf

let saveToBuffer = gdk_pixbuf_save_to_bufferv
_ = saveToBuffer

guard let pixbuf = Pixbuf(
  colorspace: GDK_COLORSPACE_RGB,
  hasAlpha: false,
  bitsPerSample: 8,
  width: 3,
  height: 2
) else {
  fatalError("gdk_pixbuf_new returned nil")
}

precondition(pixbuf.width == 3)
precondition(pixbuf.height == 2)

let pngData = try pixbuf.pngData()
precondition(Array(pngData.prefix(8)) == [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])

let jpegData = try pixbuf.jpegData()
precondition(Array(jpegData.prefix(2)) == [0xff, 0xd8])

var invalidEncodingDidThrow = false
do {
  _ = try pixbuf.data(encodedAs: "not-a-real-gdk-pixbuf-format")
} catch {
  invalidEncodingDidThrow = true
}
precondition(invalidEncodingDidThrow)

print("Imported gdk_pixbuf_save_to_bufferv and encoded Pixbuf wrapper bytes: png=\(pngData.count) jpeg=\(jpegData.count)")
SWIFT

python3 - "$output_dir/Package.swift" <<'PY'
from pathlib import Path
import sys

manifest = Path(sys.argv[1])
contents = manifest.read_text()
contents = contents.replace(
'''  products: [
    .library(name: "CGdkPixbuf", targets: ["CGdkPixbuf"]),
    .library(name: "GIRRuntime", targets: ["GIRRuntime"]),
    .library(name: "GdkPixbuf", targets: ["GdkPixbuf"]),
  ],''',
'''  products: [
    .library(name: "CGdkPixbuf", targets: ["CGdkPixbuf"]),
    .library(name: "GIRRuntime", targets: ["GIRRuntime"]),
    .library(name: "GdkPixbuf", targets: ["GdkPixbuf"]),
    .executable(name: "GdkPixbufSmoke", targets: ["GdkPixbufSmoke"]),
  ],'''
)
contents = contents.replace(
'''    .systemLibrary(
      name: "CGdkPixbuf",
      path: "Sources/CGdkPixbuf",
      pkgConfig: "gdk-pixbuf-2.0"
    ),
    .target(
      name: "GIRRuntime",
      dependencies: ["CGdkPixbuf"]
    ),
    .target(
      name: "GdkPixbuf",
      dependencies: ["CGdkPixbuf", "GIRRuntime"]
    ),''',
'''    .systemLibrary(
      name: "CGdkPixbuf",
      path: "Sources/CGdkPixbuf",
      pkgConfig: "gdk-pixbuf-2.0"
    ),
    .target(
      name: "GIRRuntime",
      dependencies: ["CGdkPixbuf"]
    ),
    .target(
      name: "GdkPixbuf",
      dependencies: ["CGdkPixbuf", "GIRRuntime"]
    ),
    .executableTarget(
      name: "GdkPixbufSmoke",
      dependencies: ["CGdkPixbuf", "GdkPixbuf"]
    ),'''
)
manifest.write_text(contents)
PY

swift run --package-path "$output_dir" GdkPixbufSmoke
