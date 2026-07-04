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

    return [
      GeneratedFile(
        path: "Package.swift",
        contents: packageManifest(
          packageName: packageName,
          moduleName: moduleName,
          targetPath: targetPath,
          pkgConfigName: pkgConfigName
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
    pkgConfigName: String
  ) -> String {
    """
    // swift-tools-version: 6.0

    import PackageDescription

    let package = Package(
      name: "\(packageName)",
      products: [
        .library(name: "\(moduleName)", targets: ["\(moduleName)"]),
      ],
      targets: [
        .systemLibrary(
          name: "\(moduleName)",
          path: "\(targetPath)",
          pkgConfig: "\(pkgConfigName)"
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

  private func headerGuard(for moduleName: String) -> String {
    let scalars = moduleName.unicodeScalars.map { scalar in
      CharacterSet.alphanumerics.contains(scalar) ? Character(scalar).uppercased() : "_"
    }
    return "\(scalars.joined())_H"
  }
}
