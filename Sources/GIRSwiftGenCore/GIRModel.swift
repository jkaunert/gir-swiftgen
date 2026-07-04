//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for Swift project authors
//

import Foundation

public struct GIRRepository: Equatable {
  public var version: String?
  public var packages: [GIRPackage]
  public var includes: [GIRInclude]
  public var namespaces: [GIRNamespace]

  public init(
    version: String? = nil,
    packages: [GIRPackage] = [],
    includes: [GIRInclude] = [],
    namespaces: [GIRNamespace] = []
  ) {
    self.version = version
    self.packages = packages
    self.includes = includes
    self.namespaces = namespaces
  }
}

public struct GIRPackage: Equatable {
  public var name: String

  public init(name: String) {
    self.name = name
  }
}

public struct GIRInclude: Equatable {
  public var name: String

  public init(name: String) {
    self.name = name
  }
}

public struct GIRNamespace: Equatable {
  public var name: String
  public var version: String?
  public var cIdentifierPrefixes: String?
  public var cSymbolPrefixes: String?
  public var sharedLibrary: String?

  public init(
    name: String,
    version: String? = nil,
    cIdentifierPrefixes: String? = nil,
    cSymbolPrefixes: String? = nil,
    sharedLibrary: String? = nil
  ) {
    self.name = name
    self.version = version
    self.cIdentifierPrefixes = cIdentifierPrefixes
    self.cSymbolPrefixes = cSymbolPrefixes
    self.sharedLibrary = sharedLibrary
  }
}

public enum GIRError: Error, Equatable, CustomStringConvertible {
  case missingNamespace
  case missingNamespaceName
  case xmlParseFailed(String)

  public var description: String {
    switch self {
    case .missingNamespace:
      "The GIR repository does not contain a namespace."
    case .missingNamespaceName:
      "A GIR namespace is missing its name."
    case let .xmlParseFailed(message):
      "Could not parse GIR XML: \(message)"
    }
  }
}
