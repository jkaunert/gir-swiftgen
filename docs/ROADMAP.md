# Roadmap

## M0: Package Spike

- Root Swift package with `gir-swiftgen` CLI.
- Fixture-backed parser tests.
- Deterministic system-library output for `GdkPixbuf-2.0.gir`.

## M1: Live C Import Proof

- Validate generated `CGdkPixbuf` on Linux with `libgdk-pixbuf-2.0-dev` or the
  distro equivalent installed.
- Compile a Swift smoke test that imports `CGdkPixbuf` and references
  `gdk_pixbuf_save_to_bufferv`.
- Keep the live proof repeatable through `scripts/smoke-gdkpixbuf-import.sh`
  and `scripts/docker-smoke-gdkpixbuf-import.sh`.
- Keep importer-shape inspection repeatable through
  `scripts/inspect-gdkpixbuf-import.sh` and
  `scripts/docker-inspect-gdkpixbuf-import.sh`.
- Add fixtures for `GLib-2.0`, `GObject-2.0`, `Gdk-4.0`, and `Gtk-4.0`.

## M2: GIR IR

- Parse classes, records, functions, methods, parameters, return values,
  properties, and ownership transfer.
- Preserve C identifiers, C types, GIR type names, GLib type metadata, and
  GObject ref/unref hooks needed for Swift wrapper APIs.
- Defer wrapper emission until runtime ownership and `GValue` primitives exist.

## M3: Runtime Primitives

- Generate a small runtime target for each emitted package.
- Add initial `GObject` retain/release, `GValue`, GType lookup, and nullable
  pointer handling primitives.
- Extend runtime coverage to `GError` and `GBytes`.
- Keep memory ownership rules explicit and testable.

## M4: GdkPixbuf and GdkTexture Wrapper Slice

- Generate initial namespace wrapper targets from GIR class metadata.
- Generate enough wrappers to create or receive `GdkPixbuf` and `GdkTexture`
  values. The first slice covers `GdkPixbuf.Pixbuf` construction and readable
  `gint` properties.
- Expose PNG/JPEG bytes for `GdkPixbuf` through generated `Pixbuf` helpers.
- Expose PNG bytes for `GdkTexture`.

## M5: Swift Testing Adapter

- Return to the `swift-testing` repository with a narrow optional adapter.
- Add image attachment conformances for the generated GTK/GdkPixbuf types.
- Keep the broad generator outside the Swift Testing package.
