//
// VisitedFile.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation
import SwiftSyntaxParser

/// Represents a Swift source file to be analyzed by Sitrep.
///
/// This type encapsulates the file's URL (if present), and uses a `FileVisitor`
/// to perform a syntax-tree walk using the SwiftSyntaxParser library. It supports creation
/// either from a file URL or from a raw Swift source code string, immediately parsing and walking
/// the syntax tree upon initialization.
///
/// The `VisitedFile` struct exposes a method for serializing the file's parsed tree structure
/// as pretty-printed JSON, useful for debugging and testing.
///
/// - Note: This type is primarily used internally by Sitrep to manage per-file analysis state.
///
/// - Parameters:
///   - url: The file URL, if this instance represents a file on disk. May be `nil` if initialized from a string.
///   - results: The `FileVisitor` that holds the results of scanning the syntax tree.
///
/// - Methods:
///   - `init(url:)`: Initializes the file by parsing the Swift code at the given URL and performing a syntax tree walk.
///   - `init(sourceCode:)`: Initializes the file by parsing the provided Swift source code string and performing a syntax tree walk.
///   - `debugPrint()`: Serializes the file's parsed syntax tree as pretty-printed JSON for testing purposes.
///
/// - SeeAlso: `FileVisitor`, `SwiftSyntaxParser`, `SyntaxParser`
public struct VisitedFile {
    /// The file URL this is scanning
    let url: URL?

    /// The active scanner that walks through the code
    var results: FileVisitor

    /// Initializes a `VisitedFile` instance by parsing and analyzing the Swift source code at the specified file URL.
    ///
    /// This initializer attempts to parse the Swift file found at the given `url` using `SwiftSyntaxParser`.
    /// Upon successful parsing, it uses a `FileVisitor` to walk the file's syntax tree and collect analysis results.
    ///
    /// - Parameter url: The location of the Swift source file to be analyzed.
    /// - Throws: An error if the file cannot be read or if parsing fails.
    /// - SeeAlso: `SwiftSyntaxParser`, `FileVisitor`
    init(url: URL) throws {
        self.url = url
        results = FileVisitor(viewMode: .fixedUp)

        let sourceFile = try SyntaxParser.parse(url)
        results.walk(sourceFile)
    }

    /// Initializes a `VisitedFile` instance with the provided Swift source code string.
    ///
    /// This initializer parses the given raw Swift source code using `SwiftSyntaxParser`, 
    /// then uses a `FileVisitor` to walk the syntax tree and gather analysis results.
    /// The resulting instance does not have an associated file URL (`url` is set to `nil`).
    ///
    /// - Parameter sourceCode: A string containing Swift source code to be parsed and analyzed.
    /// - Throws: An error if parsing the source code fails.
    /// - SeeAlso: `SwiftSyntaxParser`, `FileVisitor`
    init(sourceCode: String) throws {
        self.url = nil
        results = FileVisitor(viewMode: .fixedUp)

        let sourceFile = try SyntaxParser.parse(source: sourceCode)
        results.walk(sourceFile)
    }

    /// Serializes the parsed syntax tree of this file into pretty-printed JSON.
    ///
    /// This method encodes the `rootNode` of the `FileVisitor`'s analysis results
    /// to a JSON string, formatted for readability. It is intended primarily for
    /// debugging, testing, or inspecting the structure of the parsed Swift source.
    ///
    /// - Returns: A human-readable JSON string representing the file's syntax tree.
    /// - Throws: An error if encoding the syntax tree to JSON fails.
    ///
    /// - Note: The structure of the output is determined by the implementation
    ///   of the `rootNode` property and its conformance to `Encodable`.
    ///
    /// - SeeAlso: `FileVisitor.rootNode`, `JSONEncoder`
    public func debugPrint() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let encoded = try encoder.encode(results.rootNode)
        let json = String(decoding: encoded, as: UTF8.self)
        return json
    }
}
