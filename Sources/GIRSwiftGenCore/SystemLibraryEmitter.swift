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
    let wrapperTargetName = Self.defaultWrapperModuleName(for: namespace)

    return [
      GeneratedFile(
        path: "Package.swift",
        contents: packageManifest(
          packageName: packageName,
          moduleName: moduleName,
          targetPath: targetPath,
          pkgConfigName: pkgConfigName,
          runtimeTargetName: runtimeTargetName,
          wrapperTargetName: wrapperTargetName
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
      GeneratedFile(
        path: "Sources/\(wrapperTargetName)/\(wrapperTargetName).swift",
        contents: wrapperSource(namespace: namespace, moduleName: moduleName, runtimeTargetName: runtimeTargetName)
      ),
    ]
  }

  static func defaultModuleName(for namespace: GIRNamespace) -> String {
    if ["Gtk", "Gdk"].contains(namespace.name), let majorVersion = namespace.version?.split(separator: ".").first {
      return "C\(namespace.name)\(majorVersion)"
    }
    return "C\(namespace.name)"
  }

  static func defaultWrapperModuleName(for namespace: GIRNamespace) -> String {
    if ["Gtk", "Gdk"].contains(namespace.name), let majorVersion = namespace.version?.split(separator: ".").first {
      return "\(namespace.name)\(majorVersion)"
    }
    return namespace.name
  }

  private func packageManifest(
    packageName: String,
    moduleName: String,
    targetPath: String,
    pkgConfigName: String,
    runtimeTargetName: String,
    wrapperTargetName: String
  ) -> String {
    """
    // swift-tools-version: 6.0

    import PackageDescription

    let package = Package(
      name: "\(packageName)",
      products: [
        .library(name: "\(moduleName)", targets: ["\(moduleName)"]),
        .library(name: "\(runtimeTargetName)", targets: ["\(runtimeTargetName)"]),
        .library(name: "\(wrapperTargetName)", targets: ["\(wrapperTargetName)"]),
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
        .target(
          name: "\(wrapperTargetName)",
          dependencies: ["\(moduleName)", "\(runtimeTargetName)"]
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

  private func wrapperSource(
    namespace: GIRNamespace,
    moduleName: String,
    runtimeTargetName: String
  ) -> String {
    let classSources = namespace.classes
      .compactMap(wrapperClassSource)
      .joined(separator: "\n\n")

    return """
    import \(moduleName)
    import \(runtimeTargetName)

    \(classSources)
    """ + "\n"
  }

  private func wrapperClassSource(for klass: GIRClass) -> String? {
    let constructorSources = klass.methods
      .filter { $0.kind == .constructor }
      .compactMap { constructorSource($0, for: klass) }
      .joined(separator: "\n\n")
    let propertySources = klass.properties
      .compactMap(propertySource)
      .joined(separator: "\n\n")
    let methodSources = klass.methods
      .compactMap(methodSource)
      .joined(separator: "\n\n")
    let memberSources = [constructorSources, propertySources, methodSources]
      .filter { !$0.isEmpty }
      .joined(separator: "\n\n")

    return """
    public final class \(swiftTypeName(klass.name)) {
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

    \(indent(memberSources, by: 2))
    }
    """
  }

  private func methodSource(_ method: GIRCallable) -> String? {
    guard method.kind == .method, method.name == "save_to_bufferv", let cIdentifier = method.cIdentifier else {
      return nil
    }

    return """
    public func data(encodedAs type: String) throws -> [UInt8] {
      var buffer: UnsafeMutablePointer<CChar>?
      var bufferSize: UInt = 0
      var error: UnsafeMutablePointer<GError>?

      let result = \(cIdentifier)(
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
          message = "\(cIdentifier) failed"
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
    """
  }

  private func constructorSource(_ constructor: GIRCallable, for klass: GIRClass) -> String? {
    guard
      let cIdentifier = constructor.cIdentifier,
      let returnValue = constructor.returnValue,
      returnValue.type?.name == klass.name,
      let ownershipArgument = wrapperOwnershipArgument(for: returnValue.transferOwnership)
    else {
      return nil
    }

    let parameters = constructor.parameters.filter { $0.kind == .parameter }
    let swiftParameters = parameters.compactMap(swiftParameter)
    guard parameters.count == swiftParameters.count else {
      return nil
    }

    let signature = swiftParameters
      .map { "\($0.label): \($0.type)" }
      .joined(separator: ",\n  ")
    let arguments = swiftParameters
      .map(\.expression)
      .joined(separator: ", ")

    return """
    public convenience init?(
      \(signature)
    ) {
      guard let pointer = \(cIdentifier)(\(arguments)) else {
        return nil
      }
      self.init(\(ownershipArgument): pointer)
    }
    """
  }

  private func propertySource(_ property: GIRProperty) -> String? {
    guard property.readable != false, swiftPropertyType(for: property) == "Int32" else {
      return nil
    }

    let propertyName = swiftIdentifier(property.name)
    let getter = """
    let value = try! GValueBox.int()
    value.readProperty("\(property.name)", from: object)
    return value.int
    """

    guard property.writable == true else {
      return """
      public var \(propertyName): Int32 {
      \(indent(getter, by: 2))
      }
      """
    }

    let setter = """
    let value = try! GValueBox.int()
    value.int = newValue
    value.setProperty("\(property.name)", on: object)
    """

    return """
    public var \(propertyName): Int32 {
      get {
      \(indent(getter, by: 4))
      }
      set {
      \(indent(setter, by: 4))
      }
    }
    """
  }

  private func runtimeSource(moduleName: String) -> String {
    """
    import \(moduleName)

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
    """ + "\n"
  }

  private struct SwiftParameter {
    var label: String
    var type: String
    var expression: String
  }

  private func swiftParameter(_ parameter: GIRParameter) -> SwiftParameter? {
    guard let type = parameter.type else {
      return nil
    }

    let label = swiftIdentifier(parameter.name)
    switch (type.name, type.cType) {
    case ("gboolean", _), (_, "gboolean"):
      return SwiftParameter(label: label, type: "Bool", expression: "\(label) ? 1 : 0")
    case ("gint", _), (_, "gint"):
      return SwiftParameter(label: label, type: "Int32", expression: label)
    case (_, let cType?) where !cType.contains("*"):
      return SwiftParameter(label: label, type: cType, expression: label)
    default:
      return nil
    }
  }

  private func swiftPropertyType(for property: GIRProperty) -> String? {
    switch (property.type?.name, property.type?.cType) {
    case ("gint", _), (_, "gint"):
      "Int32"
    default:
      nil
    }
  }

  private func wrapperOwnershipArgument(for transferOwnership: String?) -> String? {
    switch transferOwnership {
    case "full":
      "takingOwnership"
    case "none":
      "retaining"
    default:
      nil
    }
  }

  private func swiftIdentifier(_ name: String) -> String {
    let components = name.split { $0 == "_" || $0 == "-" }.map(String.init)
    let identifier = components.enumerated().map { index, component in
      if index == 0 {
        return component
      }
      return component.prefix(1).uppercased() + component.dropFirst()
    }.joined()

    if Self.swiftKeywords.contains(identifier) {
      return "`\(identifier)`"
    }
    return identifier
  }

  private func swiftTypeName(_ name: String) -> String {
    let identifier = swiftIdentifier(name)
    if identifier.hasPrefix("`"), identifier.hasSuffix("`") {
      return identifier
    }
    return identifier.prefix(1).uppercased() + identifier.dropFirst()
  }

  private func indent(_ text: String, by spaces: Int) -> String {
    guard !text.isEmpty else {
      return text
    }
    let prefix = String(repeating: " ", count: spaces)
    return text.split(separator: "\n", omittingEmptySubsequences: false)
      .map { $0.isEmpty ? "" : prefix + $0 }
      .joined(separator: "\n")
  }

  private static let swiftKeywords: Set<String> = [
    "as", "associatedtype", "break", "case", "catch", "class", "continue",
    "default", "defer", "deinit", "do", "else", "enum", "extension",
    "fallthrough", "false", "fileprivate", "for", "func", "guard", "if",
    "import", "in", "init", "inout", "internal", "is", "let", "nil",
    "open", "operator", "private", "protocol", "public", "repeat", "return",
    "rethrows", "self", "Self", "static", "struct", "subscript", "super",
    "switch", "throw", "throws", "true", "try", "typealias", "var", "where",
    "while",
  ]

  private func headerGuard(for moduleName: String) -> String {
    let scalars = moduleName.unicodeScalars.map { scalar in
      CharacterSet.alphanumerics.contains(scalar) ? Character(scalar).uppercased() : "_"
    }
    return "\(scalars.joined())_H"
  }
}
