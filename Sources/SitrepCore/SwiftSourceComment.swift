//
// SwiftSourceComment.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// Represents a code comment, either regular or documentation, extracted from Swift source files.
///
/// The `SwiftSourceComment` structure identifies and stores a single comment from source code, along with its type.
///
/// - Parameters:
///   - type: The type of the comment, distinguishing between regular and documentation comments.
///   - text: The textual content of the comment as extracted from the code.
///
/// Use this type when you need to analyze, store, or encode comments found within Swift code.
struct SwiftSourceComment: Encodable {
    enum CommentType: String, Encodable {
        case regular, documentation
    }

    var type: CommentType
    var text: String
}
