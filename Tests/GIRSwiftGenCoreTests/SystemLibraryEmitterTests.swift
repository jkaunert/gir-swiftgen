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
  }

  func testDefaultModuleNameVersionsGtkAndGdk() {
    XCTAssertEqual(SystemLibraryEmitter.defaultModuleName(for: GIRNamespace(name: "Gtk", version: "4.0")), "CGtk4")
    XCTAssertEqual(SystemLibraryEmitter.defaultModuleName(for: GIRNamespace(name: "Gdk", version: "4.0")), "CGdk4")
  }

  func testEmitSystemLibraryPackage() throws {
    let repository = GIRRepository(
      version: "1.2",
      packages: [GIRPackage(name: "gdk-pixbuf-2.0")],
      includes: [GIRInclude(name: "gdk-pixbuf/gdk-pixbuf.h")],
      namespaces: [GIRNamespace(name: "GdkPixbuf", version: "2.0")]
    )

    let files = try SystemLibraryEmitter().emit(repository: repository)

    XCTAssertEqual(files.map(\.path), [
      "Package.swift",
      "Sources/CGdkPixbuf/CGdkPixbuf.h",
      "Sources/CGdkPixbuf/module.modulemap",
    ])

    XCTAssertEqual(files[0].contents, """
    // swift-tools-version: 6.0

    import PackageDescription

    let package = Package(
      name: "GeneratedGIRBindings",
      products: [
        .library(name: "CGdkPixbuf", targets: ["CGdkPixbuf"]),
      ],
      targets: [
        .systemLibrary(
          name: "CGdkPixbuf",
          path: "Sources/CGdkPixbuf",
          pkgConfig: "gdk-pixbuf-2.0"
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
  }
}
