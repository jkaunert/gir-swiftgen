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
#if canImport(FoundationXML)
import FoundationXML
#endif

public struct GIRParser {
  public init() {}

  public func parse(url: URL) throws -> GIRRepository {
    let parserDelegate = Delegate()
    let parser = XMLParser(contentsOf: url)
    guard let parser else {
      throw GIRError.xmlParseFailed("Unable to read \(url.path).")
    }

    parser.shouldProcessNamespaces = false
    parser.delegate = parserDelegate

    guard parser.parse() else {
      let message = parser.parserError?.localizedDescription ?? parserDelegate.parseError?.localizedDescription ?? "Unknown parser error."
      throw GIRError.xmlParseFailed(message)
    }

    if let parseError = parserDelegate.parseError {
      throw GIRError.xmlParseFailed(parseError.localizedDescription)
    }
    return parserDelegate.repository
  }
}

private final class Delegate: NSObject, XMLParserDelegate {
  var repository = GIRRepository()
  var parseError: Error?
  private var currentNamespace: GIRNamespace?

  func parser(
    _ parser: XMLParser,
    didStartElement elementName: String,
    namespaceURI: String?,
    qualifiedName qName: String?,
    attributes attributeDict: [String: String] = [:]
  ) {
    switch elementName {
    case "repository":
      repository.version = attributeDict["version"]
    case "package":
      if let name = attributeDict["name"] {
        repository.packages.append(GIRPackage(name: name))
      }
    case "c:include":
      if let name = attributeDict["name"] {
        repository.includes.append(GIRInclude(name: name))
      }
    case "namespace":
      guard let name = attributeDict["name"] else {
        parseError = GIRError.missingNamespaceName
        parser.abortParsing()
        return
      }

      currentNamespace = GIRNamespace(
        name: name,
        version: attributeDict["version"],
        cIdentifierPrefixes: attributeDict["c:identifier-prefixes"] ?? attributeDict["c:prefix"],
        cSymbolPrefixes: attributeDict["c:symbol-prefixes"],
        sharedLibrary: attributeDict["shared-library"]
      )
    default:
      break
    }
  }

  func parser(
    _ parser: XMLParser,
    didEndElement elementName: String,
    namespaceURI: String?,
    qualifiedName qName: String?
  ) {
    guard elementName == "namespace", let namespace = currentNamespace else {
      return
    }

    repository.namespaces.append(namespace)
    currentNamespace = nil
  }

  func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
    self.parseError = parseError
  }
}
