# GdkPixbuf Importer Inspection

This document records the current Swift 6.0 Linux importer shape for the
generated `CGdkPixbuf` system-library target. Reproduce it with:

```sh
scripts/docker-inspect-gdkpixbuf-import.sh
```

The Docker inspection uses `swift:6.0-jammy` with `pkg-config` and
`libgdk-pixbuf-2.0-dev`.

## Findings

- `GdkPixbuf *` imports as `Optional<OpaquePointer>`.
- `GdkPixbuf` and `_GdkPixbuf` are not imported as Swift type names.
- `GObject` and `GValue` are imported, with property APIs spelling their
  pointers as `_GObject` and `_GValue`.
- `g_object_ref` and `g_object_unref` operate on `gpointer`, imported as
  `Optional<UnsafeMutableRawPointer>`.
- Releasing a `GdkPixbuf` created from `gdk_pixbuf_new` requires an explicit
  conversion such as `g_object_unref(UnsafeMutableRawPointer(pixbuf))`.
- `G_TYPE_INT` is not imported because the macro expansion is unsupported by
  the Swift C importer.
- `g_type_from_name("gint")` works as a runtime GType lookup for `GValue`
  property access.
- `g_object_get_property` works for GdkPixbuf properties once the
  `OpaquePointer` is converted to `UnsafeMutablePointer<GObject>`.

Representative imported function shapes:

```text
gdk_pixbuf_new: @Sendable (GdkColorspace, Int32, Int32, Int32, Int32) -> Optional<OpaquePointer>
gdk_pixbuf_get_width: @Sendable (Optional<OpaquePointer>) -> Int32
g_object_unref: @Sendable (Optional<UnsafeMutableRawPointer>) -> ()
g_object_get_property: @Sendable (Optional<UnsafeMutablePointer<_GObject>>, Optional<UnsafePointer<Int8>>, Optional<UnsafeMutablePointer<_GValue>>) -> ()
```

## Generator Implications

- Module maps are enough for raw C imports, but not enough for ergonomic Swift
  bindings.
- The Swift wrapper layer must own public type identity for opaque GObject
  classes such as `GdkPixbuf`.
- Ownership transfer must come from GIR metadata, not from the raw C importer.
- The generated `GIRRuntime` target should centralize explicit retain/release
  helpers around `g_object_ref` and `g_object_unref`.
- The generated `GIRRuntime` target should provide typed `GValue` helpers and a
  strategy for GType constants. Runtime lookup via `g_type_from_name` is enough
  for the first slice; generated C shims for unsupported GType macros can come
  later.
- Generated property accessors should prefer `g_object_get_property` and
  `g_object_set_property` over variadic `g_object_get` and `g_object_set`.
- The generated wrapper target should expose Swift-owned class names. The first
  slice maps `GdkPixbuf` GIR class metadata to a public `Pixbuf` wrapper that
  stores `GObjectRef`, uses constructor return ownership to select
  `takingOwnership` vs. `retaining`, and maps readable `gint` properties to
  computed Swift properties through `GValueBox`.
