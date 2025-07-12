//
// Extensions.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// Extension for `Array` providing additional utility functions.
///
/// - Note: This extension adds a method to count the number of elements matching a given predicate.
///
/// Example usage:
/// ```swift
/// let numbers = [1, 2, 3, 4, 5]
/// let evenCount = numbers.sum { $0 % 2 == 0 } // evenCount is 2
/// ```
extension Array {
    /// Counts how many items in an array match a predicate
    func sum(where predicate: (Element) throws -> Bool) rethrows -> Int {
        var total = 0

        for item in self {
            if try predicate(item) {
                total += 1
            }
        }

        return total
    }
}

/// Extension for `String` providing utility properties and methods.
///
/// - Note: This extension adds functionalities to split a string into lines and to remove duplicate line breaks, 
///   which is useful for processing and normalizing multi-line string input.
///
/// Example usage:
/// ```swift
/// let text = "Hello\n\nWorld\n\n\n!"
/// let lines = text.lines // ["Hello", "", "World", "", "", "!"]
/// let cleaned = text.removingDuplicateLineBreaks() // "Hello\nWorld\n!"
/// ```
extension String {
    /// An array of lines in this string, created by splitting on line breaks
    var lines: [String] {
        components(separatedBy: "\n")
    }

    /// BodyStripper removes all comments and most whitespace, but it doesn't collapse multiple
    /// repeating instances do line breaks. This method does that clean up work.
    func removingDuplicateLineBreaks() -> String {
        let strippedLines = self.lines
        let nonEmptyLines = strippedLines.filter { $0.isEmpty == false }
        return nonEmptyLines.joined(separator: "\n")
    }
}
