//
// BodyStripper.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation
import SwiftSyntax

/// `BodyStripper` is a utility class derived from `SyntaxRewriter` that traverses Swift source code syntax trees
/// and strips away comments and most forms of whitespace from each token.
///
/// Its primary purpose is to clean source code bodies by:
/// - Removing all types of comments, including line comments, block comments, and documentation comments.
/// - Eliminating tab characters and space characters from token trivia.
/// - Collapsing all consecutive newlines to a single newline for more compact formatting.
///
/// This class operates at the token level, cleaning both the leading and trailing trivia for each token
/// encountered in the syntax tree. The end result is a version of the Swift source code that is devoid
/// of all comments and unnecessary whitespace, facilitating tasks like code comparison and analysis.
class BodyStripper: SyntaxRewriter {
    /// This class only scans tokens, and this method strips content from both leading and trailing trivia.
    override func visit(_ token: TokenSyntax) -> TokenSyntax {
        let leading = clean(trivia: token.leadingTrivia)
        let trailing = clean(trivia: token.trailingTrivia)
        return TokenSyntax(token.withLeadingTrivia(leading).withTrailingTrivia(trailing)) ?? token
    }

    /// Removes all comments, spaces, and tabs from the provided `Trivia`, and collapses
    /// all consecutive newlines into a single newline.
    ///
    /// - Parameter trivia: The `Trivia` instance to clean.
    /// - Returns: A new `Trivia` instance containing only non-comment, non-space, non-tab trivia,
    ///   with at most one newline in place of any group of newlines.
    ///
    /// This method iterates through each `TriviaPiece` in the input `trivia` and:
    ///   - Discards all comment pieces (`.lineComment`, `.blockComment`, `.docLineComment`, `.docBlockComment`)
    ///   - Discards all space (`.spaces`) and tab (`.tabs`) pieces
    ///   - Replaces any sequence of newlines with a single `.newlines(1)` piece
    ///   - Preserves all other trivia pieces
    func clean(trivia: Trivia) -> Trivia {
        var cleanedTrivia = [TriviaPiece]()

        for piece in trivia {
            switch piece {
            case .lineComment, .blockComment, .docLineComment, .docBlockComment:
                continue
            case .spaces:
                continue
            case .tabs:
                continue
            case .newlines:
                cleanedTrivia.append(TriviaPiece.newlines(1))
            default:
                cleanedTrivia.append(piece)
            }
        }

        return Trivia(pieces: cleanedTrivia)
    }
}
