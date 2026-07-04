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
import GIRSwiftGenCore

#if canImport(Glibc)
import Glibc
#elseif canImport(Darwin)
import Darwin
#elseif canImport(CRT)
import CRT
#endif

@main
struct GIRSwiftGenCommand {
  static func main() {
    do {
      try run(Array(CommandLine.arguments.dropFirst()))
    } catch {
      writeError("error: \(error)\n")
      exit(1)
    }
  }

  static func run(_ arguments: [String]) throws {
    guard let command = arguments.first else {
      printHelp()
      return
    }

    switch command {
    case "system-library":
      try generateSystemLibrary(Array(arguments.dropFirst()))
    case "-h", "--help", "help":
      printHelp()
    default:
      throw CommandError.unknownCommand(command)
    }
  }

  private static func generateSystemLibrary(_ arguments: [String]) throws {
    var parser = OptionParser(arguments: arguments)
    let girPath = try parser.requiredValue(for: "--gir")
    let outputPath = try parser.requiredValue(for: "--output")
    let moduleName = parser.optionalValue(for: "--module-name")
    let packageName = parser.optionalValue(for: "--package-name") ?? "GeneratedGIRBindings"
    try parser.rejectRemainingArguments()

    let repository = try GIRParser().parse(url: URL(fileURLWithPath: girPath))
    let generatedFiles = try SystemLibraryEmitter().emit(
      repository: repository,
      packageName: packageName,
      moduleName: moduleName
    )

    let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
    try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
    for generatedFile in generatedFiles {
      let fileURL = outputURL.appendingPathComponent(generatedFile.path)
      try FileManager.default.createDirectory(
        at: fileURL.deletingLastPathComponent(),
        withIntermediateDirectories: true
      )
      try generatedFile.contents.write(to: fileURL, atomically: true, encoding: .utf8)
    }
  }

  private static func printHelp() {
    print(
      """
      Usage:
        gir-swiftgen system-library --gir <path> --output <directory> [--module-name <name>] [--package-name <name>]

      Commands:
        system-library    Generate a SwiftPM system-library package from GIR C import metadata.
      """
    )
  }

  private static func writeError(_ message: String) {
    FileHandle.standardError.write(Data(message.utf8))
  }
}

private enum CommandError: Error, CustomStringConvertible {
  case missingValue(String)
  case unknownArgument(String)
  case unknownCommand(String)

  var description: String {
    switch self {
    case let .missingValue(option):
      "Missing value for \(option)."
    case let .unknownArgument(argument):
      "Unknown argument \(argument)."
    case let .unknownCommand(command):
      "Unknown command \(command)."
    }
  }
}

private struct OptionParser {
  private var arguments: [String]

  init(arguments: [String]) {
    self.arguments = arguments
  }

  mutating func requiredValue(for option: String) throws -> String {
    guard let value = optionalValue(for: option) else {
      throw CommandError.missingValue(option)
    }
    return value
  }

  mutating func optionalValue(for option: String) -> String? {
    guard let optionIndex = arguments.firstIndex(of: option) else {
      return nil
    }
    let valueIndex = arguments.index(after: optionIndex)
    guard valueIndex < arguments.endIndex else {
      return nil
    }

    let value = arguments[valueIndex]
    arguments.remove(at: valueIndex)
    arguments.remove(at: optionIndex)
    return value
  }

  func rejectRemainingArguments() throws {
    if let argument = arguments.first {
      throw CommandError.unknownArgument(argument)
    }
  }
}
