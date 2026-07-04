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

final class GIRParserTests: XCTestCase {
  func testParseExtractsSystemLibraryMetadata() throws {
    let repository = try GIRParser().parse(url: Self.gdkPixbufFixtureURL)

    XCTAssertEqual(repository.version, "1.2")
    XCTAssertEqual(repository.packages, [GIRPackage(name: "gdk-pixbuf-2.0")])
    XCTAssertEqual(repository.includes, [GIRInclude(name: "gdk-pixbuf/gdk-pixbuf.h")])
    XCTAssertEqual(repository.namespaces.count, 1)

    let namespace = try XCTUnwrap(repository.namespaces.first)
    XCTAssertEqual(namespace.name, "GdkPixbuf")
    XCTAssertEqual(namespace.version, "2.0")
    XCTAssertEqual(namespace.cIdentifierPrefixes, "Gdk")
    XCTAssertEqual(namespace.cSymbolPrefixes, "gdk")
    XCTAssertEqual(namespace.sharedLibrary, "libgdk_pixbuf-2.0.so.0")
    XCTAssertEqual(namespace.classes.count, 1)
    XCTAssertEqual(namespace.records.count, 1)
    XCTAssertEqual(namespace.functions.count, 1)
  }

  func testParseExtractsClassPropertiesAndMethods() throws {
    let namespace = try XCTUnwrap(GIRParser().parse(url: Self.gdkPixbufFixtureURL).namespaces.first)
    XCTAssertEqual(namespace.classes.count, 1)

    let pixbuf = try XCTUnwrap(namespace.classes.first)

    XCTAssertEqual(
      pixbuf,
      GIRClass(
        name: "Pixbuf",
        cType: "GdkPixbuf",
        glibTypeName: "GdkPixbuf",
        glibGetType: "gdk_pixbuf_get_type",
        glibRefFunc: "g_object_ref",
        glibUnrefFunc: "g_object_unref",
        cSymbolPrefix: "pixbuf",
        properties: pixbuf.properties,
        methods: pixbuf.methods
      )
    )
    XCTAssertEqual(pixbuf.methods.count, 2)
    XCTAssertEqual(
      pixbuf.properties,
      [
        GIRProperty(
          name: "width",
          transferOwnership: "none",
          readable: true,
          writable: false,
          type: GIRType(name: "gint", cType: "gint")
        ),
        GIRProperty(
          name: "height",
          transferOwnership: "none",
          readable: true,
          writable: false,
          type: GIRType(name: "gint", cType: "gint")
        ),
      ]
    )

    let constructor = try XCTUnwrap(pixbuf.methods.first { $0.name == "new" })
    XCTAssertEqual(
      constructor,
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
      )
    )

    let saveToBuffer = try XCTUnwrap(pixbuf.methods.first { $0.name == "save_to_bufferv" })
    XCTAssertEqual(saveToBuffer.kind, .method)
    XCTAssertEqual(saveToBuffer.name, "save_to_bufferv")
    XCTAssertEqual(saveToBuffer.cIdentifier, "gdk_pixbuf_save_to_bufferv")
    XCTAssertEqual(saveToBuffer.throwsError, true)
    XCTAssertEqual(
      saveToBuffer.returnValue,
      GIRReturnValue(
        transferOwnership: "none",
        type: GIRType(name: "gboolean", cType: "gboolean")
      )
    )
    XCTAssertEqual(
      saveToBuffer.parameters,
      [
        GIRParameter(
          kind: .instance,
          name: "pixbuf",
          transferOwnership: "none",
          type: GIRType(name: "Pixbuf", cType: "GdkPixbuf*")
        ),
        GIRParameter(
          kind: .parameter,
          name: "buffer",
          transferOwnership: "full",
          direction: "out",
          callerAllocates: false,
          type: GIRType(name: "utf8", cType: "gchar**")
        ),
        GIRParameter(
          kind: .parameter,
          name: "buffer_size",
          transferOwnership: "none",
          direction: "out",
          type: GIRType(name: "gsize", cType: "gsize*")
        ),
        GIRParameter(
          kind: .parameter,
          name: "type",
          transferOwnership: "none",
          type: GIRType(name: "utf8", cType: "char*")
        ),
        GIRParameter(
          kind: .parameter,
          name: "option_keys",
          transferOwnership: "none",
          nullable: true,
          type: GIRType(name: "utf8", cType: "char**")
        ),
        GIRParameter(
          kind: .parameter,
          name: "option_values",
          transferOwnership: "none",
          nullable: true,
          type: GIRType(name: "utf8", cType: "char**")
        ),
      ]
    )
  }

  func testParseExtractsRecordsAndNamespaceFunctions() throws {
    let namespace = try XCTUnwrap(GIRParser().parse(url: Self.gdkPixbufFixtureURL).namespaces.first)
    XCTAssertEqual(namespace.records.count, 1)
    XCTAssertEqual(namespace.functions.count, 1)

    XCTAssertEqual(
      namespace.records,
      [
        GIRRecord(
          name: "PixbufFormat",
          cType: "GdkPixbufFormat",
          glibTypeName: "GdkPixbufFormat",
          disguised: true,
          methods: [
            GIRCallable(
              kind: .method,
              name: "copy",
              cIdentifier: "gdk_pixbuf_format_copy",
              returnValue: GIRReturnValue(
                transferOwnership: "full",
                type: GIRType(name: "PixbufFormat", cType: "GdkPixbufFormat*")
              ),
              parameters: [
                GIRParameter(
                  kind: .instance,
                  name: "format",
                  transferOwnership: "none",
                  type: GIRType(name: "PixbufFormat", cType: "GdkPixbufFormat*")
                ),
              ]
            ),
          ]
        ),
      ]
    )
    XCTAssertEqual(
      namespace.functions,
      [
        GIRCallable(
          kind: .function,
          name: "get_file_info",
          cIdentifier: "gdk_pixbuf_get_file_info",
          returnValue: GIRReturnValue(
            transferOwnership: "none",
            type: GIRType(name: "PixbufFormat", cType: "GdkPixbufFormat*")
          ),
          parameters: [
            GIRParameter(
              kind: .parameter,
              name: "filename",
              transferOwnership: "none",
              type: GIRType(name: "filename", cType: "char*")
            ),
            GIRParameter(
              kind: .parameter,
              name: "width",
              transferOwnership: "none",
              direction: "out",
              type: GIRType(name: "gint", cType: "int*")
            ),
            GIRParameter(
              kind: .parameter,
              name: "height",
              transferOwnership: "none",
              direction: "out",
              type: GIRType(name: "gint", cType: "int*")
            ),
          ]
        ),
      ]
    )
  }

  private static var gdkPixbufFixtureURL: URL {
    guard let url = Bundle.module.url(
      forResource: "GdkPixbuf-2.0",
      withExtension: "gir",
      subdirectory: "Fixtures"
    ) else {
      XCTFail("Missing GdkPixbuf-2.0.gir fixture.")
      return URL(fileURLWithPath: "/dev/null")
    }
    return url
  }
}
