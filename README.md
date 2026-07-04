# GIRSwiftGen

GIRSwiftGen is a spike toward GIR-driven Swift bindings for GObject-based C
libraries. The generator treats installed GIR XML as the source of truth and
emits SwiftPM-compatible C import surfaces before layering Swift wrappers on
top.

The first target is GTK4/GdkPixbuf support needed to unblock Swift Testing image
attachments on Linux and other non-Apple platforms.

## Goals

- Generate Clang module maps and shim headers from GIR metadata instead of
  maintaining handwritten GNOME module maps.
- Generate SwiftPM system-library targets such as `CGdkPixbuf`, `CGdk4`, and
  `CGtk4`.
- Generate a small runtime layer for GObject ownership, `GValue`, `GError`,
  and `GBytes`.
- Eventually generate ergonomic Swift wrappers for GTK4/GDK4/GdkPixbuf.

## Non-Goals

- This repository should not become part of the upstream `swift-testing`
  package.
- This repository should not hand-maintain GTK, GDK, GLib, GObject, or
  GdkPixbuf module maps.
- Swift Testing should remain a downstream consumer with a narrow optional GTK
  attachment adapter.

## Current Slice

The current implementation parses repository-level GIR metadata, captures an
initial object/callable/property IR, and emits a SwiftPM package containing a
system-library target plus a generated `GIRRuntime` target. The first fixture
proves:

- `GdkPixbuf-2.0.gir` package metadata maps to `pkgConfig: "gdk-pixbuf-2.0"`.
- `c:include` metadata maps to a generated shim header.
- the namespace maps to a generated module name, currently `CGdkPixbuf`.
- `GIRRuntime` depends on the generated C module and centralizes GObject
  retain/release plus `GValue` property access primitives.
- class metadata preserves `c:type`, `glib:type-name`, `glib:get-type`, and
  GObject ref/unref functions.
- properties preserve type, readability, writability, and ownership metadata.
- functions and methods preserve C identifiers, parameters, return values, and
  transfer ownership metadata.

Run tests with:

```sh
swift test
```

Run the generator against the included fixture with:

```sh
swift run gir-swiftgen system-library \
  --gir Tests/GIRSwiftGenCoreTests/Fixtures/GdkPixbuf-2.0.gir \
  --output /tmp/gir-swiftgen-gdkpixbuf
```

Run the live GdkPixbuf import smoke on a Linux system with `pkg-config` and
`libgdk-pixbuf-2.0-dev` installed:

```sh
scripts/smoke-gdkpixbuf-import.sh
```

Or run the same proof in Docker:

```sh
scripts/docker-smoke-gdkpixbuf-import.sh
```

Inspect the Swift importer shape for GdkPixbuf/GObject pointers, GValue
properties, and unavailable C macros with:

```sh
scripts/docker-inspect-gdkpixbuf-import.sh
```

The current findings are recorded in
[`docs/IMPORTER_INSPECTION.md`](docs/IMPORTER_INSPECTION.md).
