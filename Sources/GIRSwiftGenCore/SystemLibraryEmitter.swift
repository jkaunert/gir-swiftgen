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

public struct GeneratedFile: Equatable {
  public var path: String
  public var contents: String

  public init(path: String, contents: String) {
    self.path = path
    self.contents = contents
  }
}

public struct SystemLibraryEmitter {
  public init() {}

  public func emit(
    repository: GIRRepository,
    packageName: String = "GeneratedGIRBindings",
    moduleName explicitModuleName: String? = nil
  ) throws -> [GeneratedFile] {
    guard let namespace = repository.namespaces.first else {
      throw GIRError.missingNamespace
    }

    let moduleName = explicitModuleName ?? Self.defaultModuleName(for: namespace)
    let targetPath = "Sources/\(moduleName)"
    let headerName = "\(moduleName).h"
    let pkgConfigName = repository.packages.first?.name ?? namespace.name.lowercased()
    let runtimeTargetName = "GIRRuntime"

    return [
      GeneratedFile(
        path: "Package.swift",
        contents: packageManifest(
          packageName: packageName,
          moduleName: moduleName,
          targetPath: targetPath,
          pkgConfigName: pkgConfigName,
          runtimeTargetName: runtimeTargetName
        )
      ),
      GeneratedFile(
        path: "\(targetPath)/\(headerName)",
        contents: shimHeader(moduleName: moduleName, includes: repository.includes)
      ),
      GeneratedFile(
        path: "\(targetPath)/module.modulemap",
        contents: moduleMap(moduleName: moduleName, headerName: headerName)
      ),
      GeneratedFile(
        path: "Sources/\(runtimeTargetName)/GObjectRuntime.swift",
        contents: runtimeSource(moduleName: moduleName)
      ),
    ]
  }

  static func defaultModuleName(for namespace: GIRNamespace) -> String {
    if ["Gtk", "Gdk"].contains(namespace.name), let majorVersion = namespace.version?.split(separator: ".").first {
      return "C\(namespace.name)\(majorVersion)"
    }
    return "C\(namespace.name)"
  }

  private func packageManifest(
    packageName: String,
    moduleName: String,
    targetPath: String,
    pkgConfigName: String,
    runtimeTargetName: String
  ) -> String {
    """
    // swift-tools-version: 6.0

    import PackageDescription

    let package = Package(
      name: "\(packageName)",
      products: [
        .library(name: "\(moduleName)", targets: ["\(moduleName)"]),
        .library(name: "\(runtimeTargetName)", targets: ["\(runtimeTargetName)"]),
      ],
      targets: [
        .systemLibrary(
          name: "\(moduleName)",
          path: "\(targetPath)",
          pkgConfig: "\(pkgConfigName)"
        ),
        .target(
          name: "\(runtimeTargetName)",
          dependencies: ["\(moduleName)"]
        ),
      ]
    )
    """ + "\n"
  }

  private func shimHeader(moduleName: String, includes: [GIRInclude]) -> String {
    let includeLines = includes.map { "#include <\($0.name)>" }.joined(separator: "\n")
    let guardName = headerGuard(for: moduleName)

    return """
    #ifndef \(guardName)
    #define \(guardName)

    \(includeLines)

    #endif
    """ + "\n"
  }

  private func moduleMap(moduleName: String, headerName: String) -> String {
    """
    module \(moduleName) [system] {
      header "\(headerName)"
      export *
    }
    """ + "\n"
  }

  private func runtimeSource(moduleName: String) -> String {
    """
    import \(moduleName)

    public enum GIRRuntimeError: Error, Equatable {
      case invalidGType
      case missingGType(String)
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
    """ + "\n"
  }

  private func headerGuard(for moduleName: String) -> String {
    let scalars = moduleName.unicodeScalars.map { scalar in
      CharacterSet.alphanumerics.contains(scalar) ? Character(scalar).uppercased() : "_"
    }
    return "\(scalars.joined())_H"
  }
}
