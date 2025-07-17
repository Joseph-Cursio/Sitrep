//
// FileVisitor.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation
import SwiftSyntax

/// `FileVisitor` is a subclass of `SyntaxVisitor` that parses a Swift source file
/// and organizes its structure into an analyzable tree of nodes. As it walks a file's
/// syntax tree, it collects types, functions, variables, comments, and import
/// statements, building a hierarchical representation of the file's contents.
///
/// Key responsibilities include:
/// - Tracking the root node representing the file.
/// - Managing the currently active node to support proper nesting for types and functions.
/// - Collecting all global comments and import statements found in the file.
/// - Storing the raw code body and a stripped version with whitespace and comments removed.
/// - Handling entry and exit into Swift declarations (classes, structs, enums, extensions, protocols, and functions),
///   updating the current node as appropriate.
/// - Extracting comments from leading trivia on relevant syntax nodes.
/// - Providing a utility method to synthesize type nodes from common Swift declarations.
///
/// This visitor supports further code analysis by constructing a well-organized
/// in-memory representation of a file's components, enabling downstream tasks
/// like metrics collection, code review automation, or documentation generation.
class FileVisitor: SyntaxVisitor {
    /// The top level of our tree, the file itself
    var rootNode = SwiftSourceNode()

    /// All global comments from this file
    var comments = [SwiftSourceComment]()

    /// An array of the imports this file uses
    var imports = [String]()

    /// The raw code for this file
    var body = ""

    /// The code for this file, minus comments and whitespace
    var strippedBody = ""

    /// The node that is currently active, such as a class or  function.
    lazy var current: SwiftSourceNode? = {
        rootNode
    }()

    /// Triggered on entering a class
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        create(.class, from: node)
        return .visitChildren
    }

    /// Triggered on exiting a class; moves back up the tree
    override func visitPost(_ node: ClassDeclSyntax) {
        current = current?.parent
    }

    /// Triggered on entering an enum
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        create(.enum, from: node)
        return .visitChildren
    }

    /// Triggered on exiting an enum; moves back up the tree
    override func visitPost(_ node: EnumDeclSyntax) {
        current = current?.parent
    }

    /// Triggered on exiting a single enum case
    override func visitPost(_ node: EnumCaseElementSyntax) {
        current?.swiftSourceEnumCases.append(node.identifier.text)
    }

    /// Triggered on entering an extension
    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        create(.extension, from: node)
        return .visitChildren
    }

     /// Called after visiting a syntax node, specifically after finishing traversal of the node's children.
    ///
    /// The `visitPost(_:)` method is automatically invoked by the SwiftSyntax visitor infrastructure as the visitor
    /// unwinds from a node. It is most commonly used to perform teardown or aggregation tasks that should occur after
    /// a declaration's nested contents have been processed, such as restoring traversal state, updating parent/child pointers,
    /// or finalizing metrics. In the context of `FileVisitor`, these methods are implemented to move back up the file structure
    /// tree after processing Swift type or function declarations, ensuring the current context correctly reflects the enclosing
    /// declaration.
    ///
    /// - Parameter node: The syntax node that has just been visited and whose children have already been processed.
    ///
    /// Typical usage involves resetting the "current" node to its parent, so further traversal continues at the correct scope.
    override func visitPost(_ node: ExtensionDeclSyntax) {
        current = current?.parent
    }

    /// Called by the SwiftSyntax visitor infrastructure when entering a specific type of syntax node during traversal.
    ///
    /// The `visit(_:)` method is automatically invoked as the visitor descends the syntax tree, passing in
    /// the node of interest before its children are visited. Within `FileVisitor`, this method is overridden
    /// for a variety of Swift declaration nodes (such as classes, structs, enums, functions, extensions, protocols,
    /// identifier patterns, import declarations, and source files), enabling the visitor to extract information,
    /// update internal data structures, and control traversal for each declaration encountered.
    ///
    /// Responsibilities of overridden `visit(_:)` methods include:
    /// - Creating new type, function, or variable nodes and incorporating them into the tree structure.
    /// - Extracting and storing import statements and global comments.
    /// - Determining attributes such as static-ness, throwing status, parameter lists, and return types for functions.
    /// - Updating the current context as nested declarations are entered.
    /// - Returning `.visitChildren` to indicate that the visitor should continue into the node's children.
    ///
    /// - Parameter node: The syntax node being entered. Its type determines which overridden `visit(_:)`
    ///   method is called (e.g., `ClassDeclSyntax`, `StructDeclSyntax`, `FunctionDeclSyntax`).
    /// - Returns: A `SyntaxVisitorContinueKind` value indicating whether to visit the node’s children or skip them.
    ///
    /// Example usage:
    /// ```swift
    /// override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
    ///     // Custom logic for struct declarations
    ///     return .visitChildren
    /// }
    /// ```
    ///
    /// Overriding `visit(_:)` methods is the primary mechanism for extracting structure from the source file
    /// and constructing the file’s analyzable node tree.
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        var throwingStatus = SwiftSourceFunction.ThrowingStatus.unknown
        var isStatic = false
        var returnType = ""

        // Examine this function's modifiers to figure out whether it's static
        if let modifiers = node.modifiers {
            for modifier in modifiers {
                let modifierText = modifier.withoutTrivia().name.text

                if modifierText == "static" || modifierText == "class" {
                    isStatic = true
                }
            }
        }

        // Copy in the throwing status
        if let throwsKeyword = node.signature.throwsOrRethrowsKeyword {
            if let throwsOrRethrows = SwiftSourceFunction.ThrowingStatus(rawValue: throwsKeyword.text) {
                throwingStatus = throwsOrRethrows
            }
        } else {
            throwingStatus = .none
        }

        let name = node.identifier.text

        // Flatten the list of parameters for easier storage
        let parameters = node.signature.input.parameterList.compactMap { $0.firstName?.text }

        // If we have a return type, copy it here
        if let nodeReturnType = node.signature.output?.returnType {
            returnType = "\(nodeReturnType)"
        }

        let newObject = SwiftSourceFunction(name: name, parameters: parameters, isStatic: isStatic, throwingStatus: throwingStatus, returnType: returnType)

        // Move one level deeper in our tree
        newObject.parent = current
        current?.swiftSourceFunctions.append(newObject)
        current = newObject

        return .visitChildren
    }

    /// Triggered on exiting a function; moves back up the tree
    override func visitPost(_ node: FunctionDeclSyntax) {
        current = current?.parent
    }

    /// Triggered on entering an identifer pattern – the part of a variable that contains its name
    override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
        current?.swiftSourceVariables.append(node.identifier.text)
        return .visitChildren
    }

    /// Triggered on finding an import statement
    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        let importName = node.path.description
        imports.append(importName)
        return .visitChildren
    }

    /// Triggered on entering a protocol
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        create(.protocol, from: node)
        return .visitChildren
    }

    /// Called after visiting a syntax node, specifically after finishing traversal of the node's children.
    ///
    /// The `visitPost(_:)` method is automatically invoked by the SwiftSyntax visitor infrastructure as the visitor
    /// unwinds from a node. It is most commonly used to perform teardown or aggregation tasks that should occur after
    /// a declaration's nested contents have been processed, such as restoring traversal state, updating parent/child pointers,
    /// or finalizing metrics. In the context of `FileVisitor`, these methods are implemented to move back up the file structure
    /// tree after processing Swift type or function declarations, ensuring the current context correctly reflects the enclosing
    /// declaration.
    ///
    /// - Parameter node: The syntax node that has just been visited and whose children have already been processed.
    ///
    /// Typical usage involves resetting the "current" node to its parent, so further traversal continues at the correct scope.
    override func visitPost(_ node: ProtocolDeclSyntax) {
        current = current?.parent
    }

    /// Called by the SwiftSyntax visitor infrastructure when entering a specific type of syntax node during traversal.
    ///
    /// The `visit(_:)` method is automatically invoked as the visitor descends the syntax tree, passing in
    /// the node of interest before its children are visited. Within `FileVisitor`, this method is overridden
    /// for a variety of Swift declaration nodes (such as classes, structs, enums, functions, extensions, protocols,
    /// identifier patterns, import declarations, and source files), enabling the visitor to extract information,
    /// update internal data structures, and control traversal for each declaration encountered.
    ///
    /// Responsibilities of overridden `visit(_:)` methods include:
    /// - Creating new type, function, or variable nodes and incorporating them into the tree structure.
    /// - Extracting and storing import statements and global comments.
    /// - Determining attributes such as static-ness, throwing status, parameter lists, and return types for functions.
    /// - Updating the current context as nested declarations are entered.
    /// - Returning `.visitChildren` to indicate that the visitor should continue into the node's children.
    ///
    /// - Parameter node: The syntax node being entered. Its type determines which overridden `visit(_:)`
    ///   method is called (e.g., `ClassDeclSyntax`, `StructDeclSyntax`, `FunctionDeclSyntax`).
    /// - Returns: A `SyntaxVisitorContinueKind` value indicating whether to visit the node’s children or skip them.
    ///
    /// Example usage:
    /// ```swift
    /// override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
    ///     // Custom logic for struct declarations
    ///     return .visitChildren
    /// }
    /// ```
    ///
    /// Overriding `visit(_:)` methods is the primary mechanism for extracting structure from the source file
    /// and constructing the file’s analyzable node tree.
    override func visit(_ node: SourceFileSyntax) -> SyntaxVisitorContinueKind {
        comments = comments(for: node._syntaxNode)
        body = "\(node)"
        strippedBody = body.removingDuplicateLineBreaks()
        return .visitChildren
    }

    /// Called by the SwiftSyntax visitor infrastructure when entering a specific type of syntax node during traversal.
    ///
    /// The `visit(_:)` method is automatically invoked as the visitor descends the syntax tree, passing in
    /// the node of interest before its children are visited. Within `FileVisitor`, this method is overridden
    /// for a variety of Swift declaration nodes (such as classes, structs, enums, functions, extensions, protocols,
    /// identifier patterns, import declarations, and source files), enabling the visitor to extract information,
    /// update internal data structures, and control traversal for each declaration encountered.
    ///
    /// Responsibilities of overridden `visit(_:)` methods include:
    /// - Creating new type, function, or variable nodes and incorporating them into the tree structure.
    /// - Extracting and storing import statements and global comments.
    /// - Determining attributes such as static-ness, throwing status, parameter lists, and return types for functions.
    /// - Updating the current context as nested declarations are entered.
    /// - Returning `.visitChildren` to indicate that the visitor should continue into the node's children.
    ///
    /// - Parameter node: The syntax node being entered. Its type determines which overridden `visit(_:)`
    ///   method is called (e.g., `ClassDeclSyntax`, `StructDeclSyntax`, `FunctionDeclSyntax`).
    /// - Returns: A `SyntaxVisitorContinueKind` value indicating whether to visit the node’s children or skip them.
    ///
    /// Example usage:
    /// ```swift
    /// override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
    ///     // Custom logic for struct declarations
    ///     return .visitChildren
    /// }
    /// ```
    ///
    /// Overriding `visit(_:)` methods is the primary mechanism for extracting structure from the source file
    /// and constructing the file’s analyzable node tree.
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        create(.struct, from: node)
        return .visitChildren
    }

    /// Called after visiting a syntax node, specifically after finishing traversal of the node's children.
    ///
    /// The `visitPost(_:)` method is automatically invoked by the SwiftSyntax visitor infrastructure as the visitor
    /// unwinds from a node. It is most commonly used to perform teardown or aggregation tasks that should occur after
    /// a declaration's nested contents have been processed, such as restoring traversal state, updating parent/child pointers,
    /// or finalizing metrics. In the context of `FileVisitor`, these methods are implemented to move back up the file structure
    /// tree after processing Swift type or function declarations, ensuring the current context correctly reflects the enclosing
    /// declaration.
    ///
    /// - Parameter node: The syntax node that has just been visited and whose children have already been processed.
    ///
    /// Typical usage involves resetting the "current" node to its parent, so further traversal continues at the correct scope.
    override func visitPost(_ node: StructDeclSyntax) {
        current = current?.parent
    }

    /// Converts a single `TriviaPiece` (from SwiftSyntax's trivia model) into a `SwiftSourceComment` object if the trivia
    /// represents a Swift comment, or returns `nil` otherwise.
    ///
    /// This method checks the kind of the supplied trivia piece. If the trivia is a line comment (`// ...`)
    /// or block comment (`/* ... */`), it creates a `SwiftSourceComment` of type `.regular`. If the trivia is a
    /// documentation line (`/// ...`) or documentation block comment (`/** ... */`), it creates a `SwiftSourceComment`
    /// of type `.documentation`. Any other trivia (such as whitespace, newlines, or other non-comment trivia)
    /// is ignored and results in `nil`.
    ///
    /// - Parameter trivia: A `TriviaPiece` instance representing a single element of trivia (such as a comment, whitespace, or newline).
    /// - Returns: A `SwiftSourceComment` object if the trivia represents a regular or documentation comment, or `nil` for other trivia types.
    func extractComments(from trivia: TriviaPiece) -> SwiftSourceComment? {
        switch trivia {
        case .lineComment(let text), .blockComment(let text):
            return SwiftSourceComment(type: .regular, text: text)
        case .docLineComment(let text), .docBlockComment(let text):
            return SwiftSourceComment(type: .documentation, text: text)
        default:
            return nil
        }
    }

    /// Synthesizes a type node from a Swift declaration node and adds it to the file's hierarchical structure.
    ///
    /// This method creates a new `SwiftSourceType` node (representing a class, struct, enum, extension, or protocol)
    /// from the supplied `CommonSyntax` declaration node and attaches it as a child of the current node
    /// in the syntax tree. The new node is initialized with:
    /// - The source code body for the declaration.
    /// - An (optional) stripped version of the body, with comments and whitespace removed (currently disabled for performance).
    /// - The type name and inheritance/protocol conformances.
    /// - Any leading comments found on the declaration.
    ///
    /// After creation, the new type node becomes the current node for further traversal.
    ///
    /// - Parameters:
    ///   - type: The kind of declaration being parsed (class, struct, enum, extension, or protocol).
    ///   - node: The syntax node describing the declaration, conforming to `CommonSyntax`.
    func create(_ type: SwiftSourceType.ObjectType, from node: CommonSyntax) {
        let nodeBody = "\(node)"

        // THIS CODE IS DISABLED RIGHT NOW.
        // It was designed to put all type code through a syntax parser
        // so that we could accurately remove all comments.
        // However, this is slow – if this is to be re-enabled we need to
        // make it optional.
//        let nodeBodyStripped: String
//        do {
//            let parsedBody = try SyntaxParser.parse(source: nodeBody)
//            let strippedBody = BodyStripper().visit(parsedBody)
//            nodeBodyStripped = "\(strippedBody)"
//        } catch {
//            nodeBodyStripped = ""
//        }

        // Just use an empty string in place of the commented out code above.
        let nodeBodyStripped = ""

        let inheritanceClause = node.inheritanceClause?.inheritedTypeCollection.map {
            "\($0.typeName)".trimmingCharacters(in: .whitespacesAndNewlines)
        } ?? []

        let name = node.name
            .trimmingCharacters(in: .whitespaces)

        let newObject = SwiftSourceType(type: type, name: name, inheritance: inheritanceClause, comments: comments(for: node._syntaxNode), body: nodeBody, strippedBody: nodeBodyStripped)

        newObject.parent = current
        current?.swiftSourceTypes.append(newObject)
        current = newObject
    }

    /// Extracts all comment trivia attached to the leading edge of a given Swift syntax node.
    ///
    /// This method examines the provided syntax node's leading trivia and gathers any comments present,
    /// including both regular comments (line and block comments) and documentation comments
    /// (doc line and block comments). Non-comment trivia (such as whitespace or newlines) is ignored.
    /// Each comment is converted into a `SwiftSourceComment` instance, preserving its type and text content,
    /// and all found comments are returned as an array.
    ///
    /// - Parameter node: The Swift syntax node whose leading trivia should be scanned for comments.
    /// - Returns: An array of `SwiftSourceComment` objects, each representing a comment found in the node's leading trivia.
    ///   The array will be empty if no comments are present.
    func comments(for node: Syntax) -> [SwiftSourceComment] {
        var comments = [SwiftSourceComment]()

        if let extractedComments = node.leadingTrivia?.compactMap(extractComments) {
            comments = extractedComments
        }

        return comments
    }
}

/// `CommonSyntax` is a protocol that abstracts the shared interface among several Swift syntax node types
/// representing type declarations, including classes, structs, enums, protocols, and extensions.
/// It ensures that conforming syntax nodes expose common properties and methods needed for structured analysis,
/// such as retrieving the inheritance clause, a displayable name, and the ability to access or modify leading trivia.
/// 
/// Conforming swiftSourceTypes must provide:
/// - `inheritanceClause`: The type's inheritance or protocol conformance details, if any.
/// - `name`: The identifier or descriptive name of the type declaration.
/// - `leadingTrivia`: Access to the trivia (such as comments or whitespace) that precedes the declaration.
/// - `withoutTrivia()`: A method returning a version of the node stripped of any attached trivia.
/// 
/// This protocol allows utility code and visitors to work generically with various declaration nodes,
/// making it easier to synthesize hierarchical representations and extract shared metadata during source analysis.
protocol CommonSyntax: SyntaxProtocol {
    var inheritanceClause: SwiftSyntax.TypeInheritanceClauseSyntax? { get set }
    var name: String { get }
    var leadingTrivia: SwiftSyntax.Trivia? { get set }
    func withoutTrivia() -> Self
}

/// `ClassDeclSyntax` represents a class declaration in Swift source code.
///
/// A class declaration defines a reference type that encapsulates related properties, methods,
/// and other functionality, supporting inheritance, initializers, computed properties, methods,
/// and protocol conformances. This syntax node describes the complete source representation
/// of a class, including its identifier, inheritance clause, member block, attributes, modifiers,
/// generic parameters, and any associated trivia (such as comments or whitespace).
///
/// Example Swift code represented by this syntax node:
/// ```swift
/// class Vehicle: CustomStringConvertible {
///     var speed: Double
///     func drive() { /* ... */ }
/// }
/// ```
///
/// Key properties include:
/// - `identifier`: The name of the class.
/// - `inheritanceClause`: Protocols or types that the class inherits from or conforms to.
/// - `members`: The list of properties, methods, initializers, and nested types declared within the class.
/// - `modifiers`: Declaration modifiers applied to the class (e.g., `public`, `final`, `open`).
/// - `attributes`: Attributes attached to the class declaration.
/// - `genericParameterClause`: Any generic parameters specified for the class.
/// - `genericWhereClause`: Any generic requirements specified with a `where` clause.
/// - `leadingTrivia` / `trailingTrivia`: Associated comments or whitespace.
///
/// This node is frequently used in source analysis, code generation, syntax transformations,
/// and tools that process or inspect the structure of Swift class declarations.
extension ClassDeclSyntax: CommonSyntax {
    var name: String { identifier.text }
}

/// `EnumDeclSyntax` represents an enumeration (enum) declaration in Swift source code.
///
/// An enum declaration defines a type that consists of a group of related values and enables type-safe manipulation
/// of those values within Swift programs. Enum cases can represent different possible states, options, or categories,
/// and enums can include associated values, raw values, methods, initializers, protocol conformances, and nested types.
/// This syntax node captures the complete source representation of an enum, including its identifier, inheritance clause,
/// member block, attached attributes, modifiers, generic parameters, and any associated trivia (such as comments or whitespace).
///
/// Example Swift code represented by this syntax node:
/// ```swift
/// enum Direction: String, Codable {
///     case north
///     case south
///     case east
///     case west
/// }
/// ```
///
/// Key properties include:
/// - `identifier`: The name of the enumeration.
/// - `inheritanceClause`: Protocols or types that the enum conforms to.
/// - `members`: The list of cases, computed properties, methods, initializers, nested types, and other declarations inside the enum.
/// - `modifiers`: Declaration modifiers applied to the enum (e.g., `public`, `private`, `indirect`).
/// - `attributes`: Attributes attached to the enum declaration.
/// - `genericParameters`: Any generic parameters specified for the enum.
/// - `genericWhereClause`: Any generic requirements specified with a `where` clause.
/// - `leadingTrivia` / `trailingTrivia`: Associated comments or whitespace.
///
/// This node is frequently used in source analysis, code generation, syntax transformations, and tooling
/// that processes or inspects the structure of Swift enumeration declarations.
extension EnumDeclSyntax: CommonSyntax {
    var name: String { identifier.text }
}

/// `StructDeclSyntax` represents a struct declaration in Swift source code.
///
/// A struct declaration defines a value type that encapsulates related properties and behaviors.
/// Structs can have stored properties, computed properties, methods, initializers, conformances to protocols,
/// and can be generic. This syntax node describes the entire struct declaration including its identifier,
/// inheritance information (protocol conformances), member block, modifiers (such as access control), attributes,
/// generic parameters, and surrounding trivia (such as comments or whitespace).
///
/// Example Swift code represented by this syntax node:
/// ```swift
/// struct Point: Equatable, Codable {
///     var x: Double
///     var y: Double
/// }
/// ```
///
/// Key properties include:
/// - `identifier`: The name of the struct.
/// - `inheritanceClause`: Any protocols the struct conforms to.
/// - `members`: The list of properties, methods, initializers, and nested types declared within the struct.
/// - `modifiers`: Declaration modifiers applied to the struct (e.g., `public`, `private`).
/// - `attributes`: Attributes attached to the struct declaration.
/// - `genericParameterClause`: Any generic parameters specified for the struct.
/// - `genericWhereClause`: Any generic requirements specified with a `where` clause.
/// - `leadingTrivia` / `trailingTrivia`: Associated comments or whitespace.
///
/// This node is commonly used for source analysis, code generation, syntactic transformations, and
/// tooling related to Swift struct declarations.
extension StructDeclSyntax: CommonSyntax {
    var name: String { identifier.text }
}

/// `ProtocolDeclSyntax` represents a protocol declaration in Swift source code.
///
/// A protocol declaration defines a blueprint of methods, properties, and other requirements
/// that suit a particular task or piece of functionality. Types can adopt protocols to provide
/// concrete implementations of those requirements. This syntax node encompasses the protocol's
/// identifier, inheritance information (protocol conformances), associated type requirements,
/// member declarations, any attached attributes, modifiers (such as access control), and the
/// surrounding trivia (like comments or whitespace).
///
/// Example Swift code represented by this syntax node:
/// ```swift
/// protocol Drawable: CustomStringConvertible, Equatable {
///     func draw()
/// }
/// ```
///
/// Key properties include:
/// - `identifier`: The name of the protocol.
/// - `inheritanceClause`: Any protocols the protocol inherits from.
/// - `members`: The list of properties, methods, initializers, and associated types defined within the protocol.
/// - `modifiers`: Declaration modifiers applied to the protocol (e.g., `public`, `private`).
/// - `attributes`: Attributes attached to the protocol declaration.
/// - `genericWhereClause`: Any generic requirements specified with a `where` clause.
/// - `leadingTrivia` / `trailingTrivia`: Associated comments or whitespace.
///
/// This node is used for source analysis tasks, syntactic transformations, code navigation, and
/// tooling related to Swift protocol declarations.
extension ProtocolDeclSyntax: CommonSyntax {
    var name: String { identifier.text }
}

/// `ExtensionDeclSyntax` represents an extension declaration in Swift source code.
/// 
/// Extension declarations allow you to extend the behavior of existing types—such as
/// adding new methods, computed properties, subscripts, initializers, or protocol conformances.
/// 
/// This syntax node provides access to the extended type, any generic constraints, inheritance
/// clauses, declaration modifiers (e.g., `public`, `private`), member declarations contained
/// within the extension body, and associated trivia (such as comments and whitespace).
///
/// Example Swift code represented by this syntax node:
/// ```swift
/// extension MyStruct: CustomStringConvertible {
///     var description: String { "..." }
/// }
/// ```
///
/// Key properties include:
/// - `extendedType`: The type being extended.
/// - `inheritanceClause`: Protocols or types the extension declares conformance to.
/// - `members`: The member declarations inside the extension.
/// - `modifiers`: Any declaration modifiers applied to the extension.
/// - `genericWhereClause`: Generic requirements expressed with `where`.
/// - `attributes`: Any attributes attached to the extension.
/// - `leadingTrivia` / `trailingTrivia`: Associated comments or whitespace.
///
/// This node is used during source analysis, code transformations, and tooling that inspects
/// or modifies the structure of Swift extensions at the syntax level.
extension ExtensionDeclSyntax: CommonSyntax {
    var name: String { "\(extendedType)" }
}
