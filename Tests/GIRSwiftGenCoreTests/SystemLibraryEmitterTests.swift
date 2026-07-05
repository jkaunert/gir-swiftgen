//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for Swift project authors
//

import XCTest
@testable import GIRSwiftGenCore

final class SystemLibraryEmitterTests: XCTestCase {
  func testDefaultModuleNameKeepsGdkPixbufUnversioned() {
    let namespace = GIRNamespace(name: "GdkPixbuf", version: "2.0")

    XCTAssertEqual(SystemLibraryEmitter.defaultModuleName(for: namespace), "CGdkPixbuf")
    XCTAssertEqual(SystemLibraryEmitter.defaultWrapperModuleName(for: namespace), "GdkPixbuf")
  }

  func testDefaultModuleNameVersionsGtkAndGdk() {
    XCTAssertEqual(SystemLibraryEmitter.defaultModuleName(for: GIRNamespace(name: "Gtk", version: "4.0")), "CGtk4")
    XCTAssertEqual(SystemLibraryEmitter.defaultModuleName(for: GIRNamespace(name: "Gdk", version: "4.0")), "CGdk4")
    XCTAssertEqual(SystemLibraryEmitter.defaultWrapperModuleName(for: GIRNamespace(name: "Gtk", version: "4.0")), "Gtk4")
    XCTAssertEqual(SystemLibraryEmitter.defaultWrapperModuleName(for: GIRNamespace(name: "Gdk", version: "4.0")), "Gdk4")
  }

  func testEmitSystemLibraryPackage() throws {
    let repository = GIRRepository(
      version: "1.2",
      packages: [GIRPackage(name: "gdk-pixbuf-2.0")],
      includes: [GIRInclude(name: "gdk-pixbuf/gdk-pixbuf.h")],
      namespaces: [
        GIRNamespace(
          name: "GdkPixbuf",
          version: "2.0",
          classes: [
            GIRClass(
              name: "Pixbuf",
              properties: [
                GIRProperty(
                  name: "width",
                  readable: true,
                  writable: false,
                  type: GIRType(name: "gint", cType: "gint")
                ),
                GIRProperty(
                  name: "height",
                  readable: true,
                  writable: false,
                  type: GIRType(name: "gint", cType: "gint")
                ),
              ],
              methods: [
                GIRCallable(
                  kind: .constructor,
                  name: "new",
                  cIdentifier: "gdk_pixbuf_new",
                  returnValue: GIRReturnValue(
                    transferOwnership: "full",
                    type: GIRType(name: "Pixbuf", cType: "GdkPixbuf*")
                  ),
                  parameters: [
                    GIRParameter(
                      kind: .parameter,
                      name: "colorspace",
                      transferOwnership: "none",
                      type: GIRType(name: "Colorspace", cType: "GdkColorspace")
                    ),
                    GIRParameter(
                      kind: .parameter,
                      name: "has_alpha",
                      transferOwnership: "none",
                      type: GIRType(name: "gboolean", cType: "gboolean")
                    ),
                    GIRParameter(
                      kind: .parameter,
                      name: "bits_per_sample",
                      transferOwnership: "none",
                      type: GIRType(name: "gint", cType: "gint")
                    ),
                    GIRParameter(
                      kind: .parameter,
                      name: "width",
                      transferOwnership: "none",
                      type: GIRType(name: "gint", cType: "gint")
                    ),
                    GIRParameter(
                      kind: .parameter,
                      name: "height",
                      transferOwnership: "none",
                      type: GIRType(name: "gint", cType: "gint")
                    ),
                  ]
                ),
                GIRCallable(
                  kind: .method,
                  name: "save_to_bufferv",
                  cIdentifier: "gdk_pixbuf_save_to_bufferv"
                ),
              ]
            ),
          ]
        ),
      ]
    )

    let files = try SystemLibraryEmitter().emit(repository: repository)

    XCTAssertEqual(files.map(\.path), [
      "Package.swift",
      "Sources/CGdkPixbuf/CGdkPixbuf.h",
      "Sources/CGdkPixbuf/module.modulemap",
      "Sources/GIRRuntime/GObjectRuntime.swift",
      "Sources/GdkPixbuf/GdkPixbuf.swift",
    ])

    XCTAssertEqual(files[0].contents, """
    // swift-tools-version: 6.0

    import PackageDescription

    let package = Package(
      name: "GeneratedGIRBindings",
      products: [
        .library(name: "CGdkPixbuf", targets: ["CGdkPixbuf"]),
        .library(name: "GIRRuntime", targets: ["GIRRuntime"]),
        .library(name: "GdkPixbuf", targets: ["GdkPixbuf"]),
      ],
      targets: [
        .systemLibrary(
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
      ]
    )
    """ + "\n")

    XCTAssertEqual(files[1].contents, """
    #ifndef CGDKPIXBUF_H
    #define CGDKPIXBUF_H

    #include <gdk-pixbuf/gdk-pixbuf.h>

    #endif
    """ + "\n")

    XCTAssertEqual(files[2].contents, """
    module CGdkPixbuf [system] {
      header "CGdkPixbuf.h"
      export *
    }
    """ + "\n")

    XCTAssertEqual(files[3].contents, """
    import CGdkPixbuf

    public enum GIRRuntimeError: Error, Equatable {
      case invalidGType
      case missingGType(String)
      case operationFailed(String)
    }

    public final class GObjectRef {
      public let opaquePointer: OpaquePointer

      public init(takingOwnership pointer: OpaquePointer) {
        self.opaquePointer = pointer
      }

      public convenience init?(takingOwnership pointer: OpaquePointer?) {
        guard let pointer else {
          return nil
        }
        self.init(takingOwnership: pointer)
      }

      public init(retaining pointer: OpaquePointer) {
        _ = g_object_ref(UnsafeMutableRawPointer(pointer))
        self.opaquePointer = pointer
      }

      public convenience init?(retaining pointer: OpaquePointer?) {
        guard let pointer else {
          return nil
        }
        self.init(retaining: pointer)
      }

      deinit {
        g_object_unref(rawPointer)
      }

      public var rawPointer: UnsafeMutableRawPointer {
        UnsafeMutableRawPointer(opaquePointer)
      }

      public var gObjectPointer: UnsafeMutablePointer<GObject> {
        UnsafeMutablePointer<GObject>(opaquePointer)
      }
    }

    public enum GTypeLookup {
      public static func type(named name: String) throws -> UInt {
        let type = g_type_from_name(name)
        guard type != 0 else {
          throw GIRRuntimeError.missingGType(name)
        }
        return type
      }
    }

    public final class GValueBox {
      private var storage = GValue()
      private var initialized = false

      public init(gType: UInt) throws {
        guard gType != 0 else {
          throw GIRRuntimeError.invalidGType
        }
        _ = g_value_init(&storage, gType)
        initialized = true
      }

      public convenience init(typeName: String) throws {
        try self.init(gType: GTypeLookup.type(named: typeName))
      }

      deinit {
        if initialized {
          g_value_unset(&storage)
        }
      }

      public static func int() throws -> GValueBox {
        try GValueBox(typeName: "gint")
      }

      public var int: Int32 {
        get {
          g_value_get_int(&storage)
        }
        set {
          g_value_set_int(&storage, newValue)
        }
      }

      public func readProperty(_ name: String, from object: GObjectRef) {
        g_object_get_property(object.gObjectPointer, name, &storage)
      }

      public func setProperty(_ name: String, on object: GObjectRef) {
        g_object_set_property(object.gObjectPointer, name, &storage)
      }

      public func withUnsafePointer<Result>(
        _ body: (UnsafePointer<GValue>) throws -> Result
      ) rethrows -> Result {
        try Swift.withUnsafePointer(to: storage) { pointer in
          try body(pointer)
        }
      }

      public func withUnsafeMutablePointer<Result>(
        _ body: (UnsafeMutablePointer<GValue>) throws -> Result
      ) rethrows -> Result {
        try Swift.withUnsafeMutablePointer(to: &storage) { pointer in
          try body(pointer)
        }
      }
    }
    """ + "\n")

    XCTAssertEqual(files[4].contents, """
    import CGdkPixbuf
    import GIRRuntime

    public final class Pixbuf {
      public let object: GObjectRef

      public init(takingOwnership pointer: OpaquePointer) {
        self.object = GObjectRef(takingOwnership: pointer)
      }

      public convenience init?(takingOwnership pointer: OpaquePointer?) {
        guard let pointer else {
          return nil
        }
        self.init(takingOwnership: pointer)
      }

      public init(retaining pointer: OpaquePointer) {
        self.object = GObjectRef(retaining: pointer)
      }

      public convenience init?(retaining pointer: OpaquePointer?) {
        guard let pointer else {
          return nil
        }
        self.init(retaining: pointer)
      }

      public var opaquePointer: OpaquePointer {
        object.opaquePointer
      }

      public convenience init?(
        colorspace: GdkColorspace,
        hasAlpha: Bool,
        bitsPerSample: Int32,
        width: Int32,
        height: Int32
      ) {
        guard let pointer = gdk_pixbuf_new(colorspace, hasAlpha ? 1 : 0, bitsPerSample, width, height) else {
          return nil
        }
        self.init(takingOwnership: pointer)
      }

      public var width: Int32 {
        let value = try! GValueBox.int()
        value.readProperty("width", from: object)
        return value.int
      }

      public var height: Int32 {
        let value = try! GValueBox.int()
        value.readProperty("height", from: object)
        return value.int
      }

      public func data(encodedAs type: String) throws -> [UInt8] {
        var buffer: UnsafeMutablePointer<CChar>?
        var bufferSize: UInt = 0
        var error: UnsafeMutablePointer<GError>?

        let result = gdk_pixbuf_save_to_bufferv(
          opaquePointer,
          &buffer,
          &bufferSize,
          type,
          nil,
          nil,
          &error
        )

        defer {
          if let error {
            g_error_free(error)
          }
        }

        guard result != 0 else {
          let message: String
          if let error, let cMessage = error.pointee.message {
            message = String(cString: cMessage)
          } else {
            message = "gdk_pixbuf_save_to_bufferv failed"
          }
          throw GIRRuntimeError.operationFailed(message)
        }

        guard let buffer else {
          return []
        }
        defer {
          g_free(UnsafeMutableRawPointer(buffer))
        }

        return Array(
          UnsafeBufferPointer(
            start: UnsafeRawPointer(buffer).assumingMemoryBound(to: UInt8.self),
            count: Int(bufferSize)
          )
        )
      }

      public func pngData() throws -> [UInt8] {
        try data(encodedAs: "png")
      }

      public func jpegData() throws -> [UInt8] {
        try data(encodedAs: "jpeg")
      }
    }
    """ + "\n")
  }
}
