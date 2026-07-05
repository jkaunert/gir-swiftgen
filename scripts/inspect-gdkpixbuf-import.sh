#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_dir="${OUTPUT_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/gir-swiftgen-gdkpixbuf-inspect.XXXXXX")}"
swift_package_args=(--package-path "$repo_root")

if [[ -n "${SWIFT_BUILD_PATH:-}" ]]; then
  swift_package_args+=(--build-path "$SWIFT_BUILD_PATH")
fi

swift run "${swift_package_args[@]}" gir-swiftgen system-library \
  --gir "$repo_root/Tests/GIRSwiftGenCoreTests/Fixtures/GdkPixbuf-2.0.gir" \
  --output "$output_dir"

mkdir -p "$output_dir/Sources/GdkPixbufImportInspection"
cat > "$output_dir/Sources/GdkPixbufImportInspection/main.swift" <<'SWIFT'
import CGdkPixbuf
import GdkPixbuf
import GIRRuntime

print("gdk_pixbuf_new: \(type(of: gdk_pixbuf_new))")
print("gdk_pixbuf_get_width: \(type(of: gdk_pixbuf_get_width))")
print("gdk_pixbuf_save_to_bufferv: \(type(of: gdk_pixbuf_save_to_bufferv))")
print("g_object_ref: \(type(of: g_object_ref))")
print("g_object_unref: \(type(of: g_object_unref))")
print("g_object_get_property: \(type(of: g_object_get_property))")
print("g_object_set_property: \(type(of: g_object_set_property))")
print("g_value_init: \(type(of: g_value_init))")
print("g_value_unset: \(type(of: g_value_unset))")
print("g_value_get_int: \(type(of: g_value_get_int))")

let maybePixbuf = gdk_pixbuf_new(GDK_COLORSPACE_RGB, 0, 8, 3, 2)
print("gdk_pixbuf_new result: \(type(of: maybePixbuf))")

guard let pixbuf = maybePixbuf else {
  fatalError("gdk_pixbuf_new returned nil")
}
let object = GObjectRef(takingOwnership: pixbuf)

print("unwrapped pixbuf: \(type(of: pixbuf))")
print("direct width: \(gdk_pixbuf_get_width(object.opaquePointer))")
print("direct height: \(gdk_pixbuf_get_height(object.opaquePointer))")

let intType = g_type_from_name("gint")
precondition(intType != 0, "g_type_from_name(\"gint\") returned 0")

var widthValue = GValue()
g_value_init(&widthValue, intType)
g_object_get_property(object.gObjectPointer, "width", &widthValue)
print("property width: \(g_value_get_int(&widthValue))")
g_value_unset(&widthValue)

var heightValue = GValue()
g_value_init(&heightValue, intType)
g_object_get_property(object.gObjectPointer, "height", &heightValue)
print("property height: \(g_value_get_int(&heightValue))")
g_value_unset(&heightValue)

let runtimeWidth = try! GValueBox.int()
runtimeWidth.readProperty("width", from: object)
print("runtime property width: \(runtimeWidth.int)")
print("released via GObjectRef.deinit")

guard let wrapperPixbuf = Pixbuf(
  colorspace: GDK_COLORSPACE_RGB,
  hasAlpha: false,
  bitsPerSample: 8,
  width: 3,
  height: 2
) else {
  fatalError("Pixbuf wrapper initializer returned nil")
}
print("wrapper width: \(wrapperPixbuf.width)")
print("wrapper height: \(wrapperPixbuf.height)")
let pngData = try wrapperPixbuf.pngData()
let jpegData = try wrapperPixbuf.jpegData()
print("wrapper png bytes: \(pngData.count)")
print("wrapper jpeg bytes: \(jpegData.count)")
SWIFT

mkdir -p "$output_dir/Sources/GdkPixbufUnavailableTypeCheck"
cat > "$output_dir/Sources/GdkPixbufUnavailableTypeCheck/main.swift" <<'SWIFT'
import CGdkPixbuf

let pixbufAlias: GdkPixbuf? = nil
let pixbufStruct: _GdkPixbuf? = nil

_ = pixbufAlias
_ = pixbufStruct
SWIFT

mkdir -p "$output_dir/Sources/GTypeMacroUnavailableCheck"
cat > "$output_dir/Sources/GTypeMacroUnavailableCheck/main.swift" <<'SWIFT'
import CGdkPixbuf

let intType = G_TYPE_INT
_ = intType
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
    .executable(name: "GdkPixbufImportInspection", targets: ["GdkPixbufImportInspection"]),
    .executable(name: "GdkPixbufUnavailableTypeCheck", targets: ["GdkPixbufUnavailableTypeCheck"]),
    .executable(name: "GTypeMacroUnavailableCheck", targets: ["GTypeMacroUnavailableCheck"]),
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
      name: "GdkPixbufImportInspection",
      dependencies: ["CGdkPixbuf", "GIRRuntime", "GdkPixbuf"]
    ),
    .executableTarget(
      name: "GdkPixbufUnavailableTypeCheck",
      dependencies: ["CGdkPixbuf"]
    ),
    .executableTarget(
      name: "GTypeMacroUnavailableCheck",
      dependencies: ["CGdkPixbuf"]
    ),'''
)
manifest.write_text(contents)
PY

swift run --package-path "$output_dir" GdkPixbufImportInspection

typecheck_log="$output_dir/gdkpixbuf-unavailable-typecheck.log"
if swift build --package-path "$output_dir" --product GdkPixbufUnavailableTypeCheck >"$typecheck_log" 2>&1; then
  echo "error: expected GdkPixbuf type-name check to fail" >&2
  exit 1
fi
grep -q "cannot find type 'GdkPixbuf' in scope" "$typecheck_log"
grep -q "cannot find type '_GdkPixbuf' in scope" "$typecheck_log"
echo "confirmed: GdkPixbuf and _GdkPixbuf are not imported as Swift type names"

macro_log="$output_dir/gtype-macro-unavailable.log"
if swift build --package-path "$output_dir" --product GTypeMacroUnavailableCheck >"$macro_log" 2>&1; then
  echo "error: expected G_TYPE_INT macro check to fail" >&2
  exit 1
fi
grep -q "macro 'G_TYPE_INT' unavailable" "$macro_log"
echo "confirmed: G_TYPE_INT is unavailable through the Swift C importer"
