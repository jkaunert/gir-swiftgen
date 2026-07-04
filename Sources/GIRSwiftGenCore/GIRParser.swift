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
  private var currentClass: GIRClass?
  private var currentRecord: GIRRecord?
  private var currentProperty: GIRProperty?
  private var currentCallable: GIRCallable?
  private var currentCallableOwner: CallableOwner?
  private var currentReturnValue: GIRReturnValue?
  private var currentParameter: GIRParameter?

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
    case "class":
      guard currentNamespace != nil, currentClass == nil else {
        return
      }

      currentClass = GIRClass(
        name: attributeDict["name"] ?? "",
        cType: attributeDict["c:type"],
        glibTypeName: attributeDict["glib:type-name"],
        glibGetType: attributeDict["glib:get-type"],
        glibRefFunc: attributeDict["glib:ref-func"],
        glibUnrefFunc: attributeDict["glib:unref-func"],
        cSymbolPrefix: attributeDict["c:symbol-prefix"],
        parent: attributeDict["parent"]
      )
    case "record":
      guard currentNamespace != nil, currentRecord == nil else {
        return
      }

      currentRecord = GIRRecord(
        name: attributeDict["name"] ?? "",
        cType: attributeDict["c:type"],
        glibTypeName: attributeDict["glib:type-name"],
        glibGetType: attributeDict["glib:get-type"],
        disguised: parseBool(attributeDict["disguised"]),
        foreign: parseBool(attributeDict["foreign"])
      )
    case "property":
      guard currentClass != nil, currentProperty == nil else {
        return
      }

      currentProperty = GIRProperty(
        name: attributeDict["name"] ?? "",
        transferOwnership: attributeDict["transfer-ownership"],
        readable: parseBool(attributeDict["readable"]),
        writable: parseBool(attributeDict["writable"]),
        constructOnly: parseBool(attributeDict["construct-only"])
      )
    case "function", "method", "constructor":
      guard currentNamespace != nil, currentCallable == nil else {
        return
      }

      currentCallable = GIRCallable(
        kind: callableKind(for: elementName),
        name: attributeDict["name"] ?? "",
        cIdentifier: attributeDict["c:identifier"],
        throwsError: parseBool(attributeDict["throws"])
      )
      currentCallableOwner = callableOwner()
    case "return-value":
      guard currentCallable != nil, currentReturnValue == nil else {
        return
      }

      currentReturnValue = GIRReturnValue(
        transferOwnership: attributeDict["transfer-ownership"]
      )
    case "parameter", "instance-parameter":
      guard currentCallable != nil, currentParameter == nil else {
        return
      }

      currentParameter = GIRParameter(
        kind: parameterKind(for: elementName),
        name: attributeDict["name"] ?? "",
        transferOwnership: attributeDict["transfer-ownership"],
        direction: attributeDict["direction"],
        nullable: parseBool(attributeDict["nullable"]),
        callerAllocates: parseBool(attributeDict["caller-allocates"])
      )
    case "type":
      let type = GIRType(
        name: attributeDict["name"],
        cType: attributeDict["c:type"]
      )
      if currentParameter != nil {
        currentParameter?.type = type
      } else if currentReturnValue != nil {
        currentReturnValue?.type = type
      } else if currentProperty != nil {
        currentProperty?.type = type
      }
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
    switch elementName {
    case "parameter", "instance-parameter":
      if let parameter = currentParameter {
        currentCallable?.parameters.append(parameter)
      }
      currentParameter = nil
    case "return-value":
      currentCallable?.returnValue = currentReturnValue
      currentReturnValue = nil
    case "function", "method", "constructor":
      if let callable = currentCallable, let owner = currentCallableOwner {
        append(callable: callable, to: owner)
      }
      currentCallable = nil
      currentCallableOwner = nil
    case "property":
      if let property = currentProperty {
        currentClass?.properties.append(property)
      }
      currentProperty = nil
    case "class":
      if let klass = currentClass {
        currentNamespace?.classes.append(klass)
      }
      currentClass = nil
    case "record":
      if let record = currentRecord {
        currentNamespace?.records.append(record)
      }
      currentRecord = nil
    case "namespace":
      guard let namespace = currentNamespace else {
        return
      }
      repository.namespaces.append(namespace)
      currentNamespace = nil
    default:
      break
    }
  }

  func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
    self.parseError = parseError
  }

  private func callableOwner() -> CallableOwner {
    if currentClass != nil {
      return .class
    }
    if currentRecord != nil {
      return .record
    }
    return .namespace
  }

  private func append(callable: GIRCallable, to owner: CallableOwner) {
    switch owner {
    case .namespace:
      currentNamespace?.functions.append(callable)
    case .class:
      if callable.kind == .function {
        currentClass?.functions.append(callable)
      } else {
        currentClass?.methods.append(callable)
      }
    case .record:
      if callable.kind == .function {
        currentRecord?.functions.append(callable)
      } else {
        currentRecord?.methods.append(callable)
      }
    }
  }

  private func callableKind(for elementName: String) -> GIRCallableKind {
    switch elementName {
    case "method":
      .method
    case "constructor":
      .constructor
    default:
      .function
    }
  }

  private func parameterKind(for elementName: String) -> GIRParameterKind {
    elementName == "instance-parameter" ? .instance : .parameter
  }

  private func parseBool(_ value: String?) -> Bool? {
    switch value {
    case "1", "true":
      true
    case "0", "false":
      false
    default:
      nil
    }
  }
}

private enum CallableOwner {
  case namespace
  case `class`
  case record
}
