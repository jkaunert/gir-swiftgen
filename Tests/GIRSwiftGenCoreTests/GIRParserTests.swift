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
    XCTAssertEqual(
      repository.namespaces,
      [
        GIRNamespace(
          name: "GdkPixbuf",
          version: "2.0",
          cIdentifierPrefixes: "Gdk",
          cSymbolPrefixes: "gdk",
          sharedLibrary: "libgdk_pixbuf-2.0.so.0"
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
