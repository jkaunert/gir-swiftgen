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
  public var classes: [GIRClass]
  public var records: [GIRRecord]
  public var functions: [GIRCallable]

  public init(
    name: String,
    version: String? = nil,
    cIdentifierPrefixes: String? = nil,
    cSymbolPrefixes: String? = nil,
    sharedLibrary: String? = nil,
    classes: [GIRClass] = [],
    records: [GIRRecord] = [],
    functions: [GIRCallable] = []
  ) {
    self.name = name
    self.version = version
    self.cIdentifierPrefixes = cIdentifierPrefixes
    self.cSymbolPrefixes = cSymbolPrefixes
    self.sharedLibrary = sharedLibrary
    self.classes = classes
    self.records = records
    self.functions = functions
  }
}

public struct GIRClass: Equatable {
  public var name: String
  public var cType: String?
  public var glibTypeName: String?
  public var glibGetType: String?
  public var glibRefFunc: String?
  public var glibUnrefFunc: String?
  public var cSymbolPrefix: String?
  public var parent: String?
  public var properties: [GIRProperty]
  public var methods: [GIRCallable]
  public var functions: [GIRCallable]

  public init(
    name: String,
    cType: String? = nil,
    glibTypeName: String? = nil,
    glibGetType: String? = nil,
    glibRefFunc: String? = nil,
    glibUnrefFunc: String? = nil,
    cSymbolPrefix: String? = nil,
    parent: String? = nil,
    properties: [GIRProperty] = [],
    methods: [GIRCallable] = [],
    functions: [GIRCallable] = []
  ) {
    self.name = name
    self.cType = cType
    self.glibTypeName = glibTypeName
    self.glibGetType = glibGetType
    self.glibRefFunc = glibRefFunc
    self.glibUnrefFunc = glibUnrefFunc
    self.cSymbolPrefix = cSymbolPrefix
    self.parent = parent
    self.properties = properties
    self.methods = methods
    self.functions = functions
  }
}

public struct GIRRecord: Equatable {
  public var name: String
  public var cType: String?
  public var glibTypeName: String?
  public var glibGetType: String?
  public var disguised: Bool?
  public var foreign: Bool?
  public var methods: [GIRCallable]
  public var functions: [GIRCallable]

  public init(
    name: String,
    cType: String? = nil,
    glibTypeName: String? = nil,
    glibGetType: String? = nil,
    disguised: Bool? = nil,
    foreign: Bool? = nil,
    methods: [GIRCallable] = [],
    functions: [GIRCallable] = []
  ) {
    self.name = name
    self.cType = cType
    self.glibTypeName = glibTypeName
    self.glibGetType = glibGetType
    self.disguised = disguised
    self.foreign = foreign
    self.methods = methods
    self.functions = functions
  }
}

public struct GIRProperty: Equatable {
  public var name: String
  public var transferOwnership: String?
  public var readable: Bool?
  public var writable: Bool?
  public var constructOnly: Bool?
  public var type: GIRType?

  public init(
    name: String,
    transferOwnership: String? = nil,
    readable: Bool? = nil,
    writable: Bool? = nil,
    constructOnly: Bool? = nil,
    type: GIRType? = nil
  ) {
    self.name = name
    self.transferOwnership = transferOwnership
    self.readable = readable
    self.writable = writable
    self.constructOnly = constructOnly
    self.type = type
  }
}

public struct GIRCallable: Equatable {
  public var kind: GIRCallableKind
  public var name: String
  public var cIdentifier: String?
  public var throwsError: Bool?
  public var returnValue: GIRReturnValue?
  public var parameters: [GIRParameter]

  public init(
    kind: GIRCallableKind,
    name: String,
    cIdentifier: String? = nil,
    throwsError: Bool? = nil,
    returnValue: GIRReturnValue? = nil,
    parameters: [GIRParameter] = []
  ) {
    self.kind = kind
    self.name = name
    self.cIdentifier = cIdentifier
    self.throwsError = throwsError
    self.returnValue = returnValue
    self.parameters = parameters
  }
}

public enum GIRCallableKind: String, Equatable {
  case function
  case method
  case constructor
}

public struct GIRReturnValue: Equatable {
  public var transferOwnership: String?
  public var type: GIRType?

  public init(transferOwnership: String? = nil, type: GIRType? = nil) {
    self.transferOwnership = transferOwnership
    self.type = type
  }
}

public struct GIRParameter: Equatable {
  public var kind: GIRParameterKind
  public var name: String
  public var transferOwnership: String?
  public var direction: String?
  public var nullable: Bool?
  public var callerAllocates: Bool?
  public var type: GIRType?

  public init(
    kind: GIRParameterKind,
    name: String,
    transferOwnership: String? = nil,
    direction: String? = nil,
    nullable: Bool? = nil,
    callerAllocates: Bool? = nil,
    type: GIRType? = nil
  ) {
    self.kind = kind
    self.name = name
    self.transferOwnership = transferOwnership
    self.direction = direction
    self.nullable = nullable
    self.callerAllocates = callerAllocates
    self.type = type
  }
}

public enum GIRParameterKind: String, Equatable {
  case parameter
  case instance
}

public struct GIRType: Equatable {
  public var name: String?
  public var cType: String?

  public init(name: String? = nil, cType: String? = nil) {
    self.name = name
    self.cType = cType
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
