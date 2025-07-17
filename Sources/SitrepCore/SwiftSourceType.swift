/// Returns the top-most supertype in the inheritance chain of this type, if any.
///
/// This property traverses the `inheritance` list to locate the ultimate ancestor (the "top" type)
/// for the current type. For example, if the current type inherits from several protocols or classes,
/// this property resolves and returns the most ancestral parent type's name. If the type does not
/// inherit from any other type, or if there is no clear supertype, this property returns `nil`.
///
/// - Note: This property is useful for examining class hierarchies, identifying base types,
///         or generating documentation that represents type relationships.
///
/// - Returns: The name of the top-most ancestor type as a `String`, or `nil` if none exists.
//
// SwiftSourceType.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// One data type from our code, with a very loose definition of "type"
class SwiftSourceType: SwiftSourceNode {
    /// All the data we want to be able to write out for debugging purposes
    private enum CodingKeys: CodingKey {
        case name, type, inheritance, comments, body, strippedBody
    }

    /// The list of "types" we support
    enum ObjectType: String {
        case `class`, `enum`, `extension`, `protocol`, `struct`
    }

    /// The name of the type, eg `ViewController`
    let name: String

    /// The underlying type, e.g. class or struct
    let type: ObjectType

    /// The inheritance clauses attached to this type, including protocol conformances
    let inheritance: [String]

    /// An array of comments that describe this type
    let comments: [SwiftSourceComment]

    /// The raw source code for this type
    let body: String

    /// The source code for this type, minus empty lines and comments
    let strippedBody: String

    /// Creates an instance of SwiftSourceType
    init(type: ObjectType, name: String, inheritance: [String], comments: [SwiftSourceComment], body: String, strippedBody: String) {
        self.type = type
        self.name = name
        self.inheritance = inheritance
        self.comments = comments
        self.body = body.trimmingCharacters(in: .whitespacesAndNewlines)
        self.strippedBody = body.removingDuplicateLineBreaks()
    }

    /// Encodes the properties of this `SwiftSourceType` instance into the given encoder.
    ///
    /// This method first calls `super.encode(to:)` to encode any properties from the superclass (`SwiftSourceNode`),
    /// then encodes the `name`, `type`, `inheritance`, `comments`, `body`, and `strippedBody` properties
    /// into the provided keyed encoding container using the keys defined in `CodingKeys`.
    ///
    /// - Parameter encoder: The encoder to write data to.
    /// - Throws: An error if any values cannot be encoded, or if encoding fails.
    override func encode(to encoder: Encoder) throws {
        try super.encode(to: encoder)

        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(type.rawValue, forKey: .type)
        try container.encode(inheritance, forKey: .inheritance)
        try container.encode(comments, forKey: .comments)
        try container.encode(body, forKey: .body)
        try container.encode(strippedBody, forKey: .strippedBody)
    }
}
