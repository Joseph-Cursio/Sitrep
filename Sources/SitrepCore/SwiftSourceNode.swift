//
// SwiftSourceNode.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// `SwiftSourceNode` is the root class for all entities that can be scanned in code analysis.
/// It provides a common interface for storing collections of variables, types, functions,
/// and enum cases, as well as maintaining a reference to its parent node to represent
/// a hierarchical structure of code elements.
///
/// - Properties:
///   - parent: A weak reference to the parent `SwiftSourceNode`, allowing navigation up the node tree.
///   - swiftSourceVariables: An array containing the names of all variables defined within this node.
///   - swiftSourceTypes: An array of `SwiftSourceType` instances representing all types defined inside this node.
///   - swiftSourceFunctions: An array of `SwiftSourceFunction` instances representing all methods defined inside this node.
///   - swiftSourceEnumCases: An array containing the names of all enum cases defined within this node.
///
/// `SwiftSourceNode` conforms to `Encodable`, allowing its contents to be encoded for serialization,
/// debugging, or export purposes.
///
/// Subclasses of `SwiftSourceNode` can represent more specific code constructs and extend the functionality.
class SwiftSourceNode: Encodable {
    /// The keys we need to write for debug output
    private enum CodingKeys: CodingKey {
        case swiftSourceEnumCases, swiftSourceFunctions, swiftSourceTypes, swiftSourceVariables
    }

    /// The parent of this node, so we can navigate back up the tree
    weak var parent: SwiftSourceNode?

    /// All the variables defined by this node
    var swiftSourceVariables = [String]()

    /// All the types defined inside this node
    var swiftSourceTypes = [SwiftSourceType]()

    /// All the methods defined inside this node
    var swiftSourceFunctions = [SwiftSourceFunction]()

    /// All the enum cases defined inside this node
    var swiftSourceEnumCases = [String]()
}
