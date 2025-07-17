//
// Results.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// A structure that encapsulates the results of scanning and analyzing Swift source files within a project.
/// 
/// This type collects and organizes metadata about the files, types, and other elements found during the scan,
/// enabling summary statistics and further processing.
/// 
/// - Properties:
///   - files: An array containing all the `VisitedFile` objects detected by this scan.
///   - classes: An array containing all the classes detected across all scanned files as `SwiftSourceType` objects.
///   - structs: An array containing all the structs detected across all scanned files as `SwiftSourceType` objects.
///   - enums: An array containing all the enums detected across all scanned files as `SwiftSourceType` objects.
///   - protocols: An array containing all the protocols detected across all scanned files as `SwiftSourceType` objects.
///   - extensions: An array containing all the extensions detected across all scanned files as `SwiftSourceType` objects.
///   - imports: An `NSCountedSet` containing all the import statements detected, along with their frequency.
///   - totalCode: A concatenated string containing all source code from all files scanned.
///   - totalStrippedCode: A concatenated string containing all source code from all files, with comments and whitespace removed.
///   - longestFileLength: The number of lines in the longest file scanned.
///   - longestFile: The `VisitedFile` object representing the longest file scanned, if any.
///   - longestTypeLength: The number of lines in the longest type declaration found across all files.
///   - longestType: The `SwiftSourceType` object representing the longest type declaration found, if any.
///   - functionCount: The total number of functions detected across all files.
///   - documentedFunctionCount: The total number of functions detected that are preceded by documentation comments.
///   - totalLinesOfCode: The total number of lines of code scanned across all files (computed from `totalCode`).
///   - totalStrippedLinesOfCode: The total number of non-comment, non-whitespace lines of code scanned across all files (computed from `totalStrippedCode`).
///   - uiKitViewCount: The number of classes that directly inherit from `UIView`.
///   - uiKitViewControllerCount: The number of classes that directly inherit from `UIViewController`.
///   - swiftUIViewCount: The number of structs that conform to the `View` protocol (typically representing SwiftUI views).
public struct Results {
    /// All the files detected by this scan
    var files: [VisitedFile]

    /// All the classes detected across all files
    var classes = [SwiftSourceType]()

    /// All the structs detected across all files
    var structs = [SwiftSourceType]()

    /// All the enums detected across all files
    var enums = [SwiftSourceType]()

    /// All the protocols detected across all files
    var protocols = [SwiftSourceType]()

    /// All the extensions detected across all files
    var extensions = [SwiftSourceType]()

    /// All the imports detected across all files, stored with frequency
    var imports = NSCountedSet()

    /// A string containing all code in all files
    var totalCode = ""

    /// A string containing all stripped code in all files
    var totalStrippedCode = ""

    /// The number of lines in the longest file
    var longestFileLength = 0

    /// The VisitedFile object storing the longest file that was scanned
    var longestFile: VisitedFile?

    /// The nmber of lines in the longest type
    var longestTypeLength = 0

    /// The SwiftSourceType object storing the longest file that was scanned
    var longestType: SwiftSourceType?

    /// A count of how many functions were detected
    var functionCount = 0

    /// A count of how many functions were preceded by documentation comments
    var documentedFunctionCount = 0

    /// The total number of lines of code scanned across all files
    var totalLinesOfCode: Int {
        totalCode.lines.count
    }

    /// The total number of stripped lines of code scanned across all files
    var totalStrippedLinesOfCode: Int {
        totalStrippedCode.lines.count
    }

    /// How many classes inherit from UIView
    var uiKitViewCount: Int {
        classes.sum { $0.inheritance.first == "UIView" }
    }

    /// How many classes inherit from UIViewController
    var uiKitViewControllerCount: Int {
        classes.sum { $0.inheritance.first == "UIViewController" }
    }

    /// How many structs conform to View
    var swiftUIViewCount: Int {
        structs.sum { $0.inheritance.contains("View") }
    }
}
