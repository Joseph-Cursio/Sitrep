//
// SwiftSourceFunction.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// Represents a function or method in parsed Swift source code.
///
/// The `SwiftSourceFunction` class describes a single function or method declaration,
/// including its name, parameters, static-ness, throwing status, and return type.
/// It also provides encoding support for debug output.
///
/// - Properties:
///   - name: The function or method's name.
///   - parameters: The names of the parameters accepted by the function.
///   - isStatic: Indicates whether the function is marked as `static`.
///   - throwingStatus: Indicates if the function is non-throwing, `throws`, `rethrows`, or unknown.
///   - returnType: The return type of the function as a string.
///
/// - Nested Types:
///   - ThrowingStatus: Enum that describes whether a function is non-throwing, throws, rethrows, or is unknown.
///
/// - Usage:
///   Use `SwiftSourceFunction` to represent individual function or method declarations discovered during source analysis.
///   Properties can be accessed to inspect individual aspects of a function's declaration.
class SwiftSourceFunction: SwiftSourceNode {

    /// Describes the error propagation behavior of a function or method.
    ///
    /// The `ThrowingStatus` enumeration is used to indicate whether a function can throw errors,
    /// rethrow errors, or neither. This status informs consumers of the function's declaration about
    /// its error handling semantics, which is essential when analyzing or generating Swift source code.
    ///
    /// - Cases:
    ///   - none: The function does not throw or propagate errors.
    ///   - throws: The function is declared with the `throws` keyword and can throw errors.
    ///   - rethrows: The function is declared with the `rethrows` keyword and can rethrow errors thrown by its function parameters.
    ///   - unknown: The error propagation behavior of the function is unknown or could not be determined.
    enum ThrowingStatus: String {
        case none, `throws`, `rethrows`, unknown
    }

    /// Lists the property keys used when encoding the `SwiftSourceFunction` instance for debug output.
    ///
    /// This enumeration defines the set of keys corresponding to the properties of `SwiftSourceFunction`
    /// that are included in the encoded output. Each case represents a property that is serialized,
    /// and is used by the `encode(to:)` method to map the property values to their respective keys
    /// in the encoding container.
    ///
    /// - Cases:
    ///   - name: The function or method's name.
    ///   - parameters: The names of the parameters accepted by the function.
    ///   - isStatic: Indicates whether the function is marked as `static`.
    ///   - throwingStatus: Indicates if the function is non-throwing, `throws`, `rethrows`, or unknown.
    ///   - returnType: The return type of the function as a string.
    private enum CodingKeys: CodingKey {
        case name, parameters, isStatic, throwingStatus, returnType
    }

    /// The function name
    let name: String

    /// The parameter names received by the function
    let parameters: [String]

    /// Whether the function is static or not
    let isStatic: Bool

    /// Whether the function throws errors or not
    let throwingStatus: ThrowingStatus

    /// The data type returned by the function
    let returnType: String

    /// Initializes a new `SwiftSourceFunction` instance with the given properties.
    ///
    /// - Parameters:
    ///   - name: The name of the function or method.
    ///   - parameters: An array containing the names of the parameters accepted by the function.
    ///   - isStatic: A Boolean value indicating whether the function is marked as `static`.
    ///   - throwingStatus: The throwing status of the function (`none`, `throws`, `rethrows`, or `unknown`).
    ///   - returnType: The return type of the function as a string.
    ///
    /// - Returns: An initialized `SwiftSourceFunction` instance representing the specified function or method.
    init(name: String, parameters: [String], isStatic: Bool, throwingStatus: ThrowingStatus, returnType: String) {
        self.name = name
        self.parameters = parameters
        self.isStatic = isStatic
        self.throwingStatus = throwingStatus
        self.returnType = returnType
    }

    /// Encodes the properties of the `SwiftSourceFunction` instance into the provided encoder.
    ///
    /// This method first calls the superclass's `encode(to:)` implementation to ensure any inherited
    /// properties are also encoded. Then, it encodes the `SwiftSourceFunction`-specific properties (`name`, `parameters`,
    /// `isStatic`, `throwingStatus`, and `returnType`) into the encoder using a keyed container.
    ///
    /// - Parameter encoder: The encoder to encode data into.
    /// - Throws: An error if encoding any of the properties fails.
    override func encode(to encoder: Encoder) throws {
        try super.encode(to: encoder)

        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(parameters, forKey: .parameters)
        try container.encode(isStatic, forKey: .isStatic)
        try container.encode(throwingStatus.rawValue, forKey: .throwingStatus)
        try container.encode(returnType, forKey: .returnType)
    }
}
