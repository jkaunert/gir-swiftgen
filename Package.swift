// swift-tools-version: 6.0

//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for Swift project authors
//

import PackageDescription

let package = Package(
  name: "GIRSwiftGen",
  products: [
    .executable(name: "gir-swiftgen", targets: ["GIRSwiftGen"]),
    .library(name: "GIRSwiftGenCore", targets: ["GIRSwiftGenCore"]),
  ],
  targets: [
    .target(name: "GIRSwiftGenCore"),
    .executableTarget(
      name: "GIRSwiftGen",
      dependencies: ["GIRSwiftGenCore"]
    ),
    .testTarget(
      name: "GIRSwiftGenCoreTests",
      dependencies: ["GIRSwiftGenCore"],
      resources: [
        .copy("Fixtures"),
      ]
    ),
  ]
)
