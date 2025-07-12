//
// Report.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation

/// `Report` is the root structure representing a summarized analysis of a Swift project,
/// designed for serialization as a JSON report. It aggregates statistical information
/// about the project, such as file scan metrics, object counts, import usage, and inheritance patterns.
///
/// This structure organizes all computed metrics into logical categories:
/// - `Scan`: General scan-related statistics, such as file counts and line totals.
/// - `Object`: Counts for different Swift constructs (structs, classes, enums, etc.).
/// - `imports`: A list of import statements and their frequency.
/// - `inheritances`: A list of inheritance relationships and their frequency.
///
/// The `Report` structure and its nested types conform to `Codable` for straightforward
/// encoding and decoding.
public struct Report: Codable {

    /// `Stat` represents a named integer value, used for reporting
    /// individual statistics within a report. Each `Stat` contains a
    /// descriptive name and a corresponding numeric value, allowing
    /// for flexible reporting of various metrics such as counts or
    /// measurements. This structure is typically used to represent
    /// statistics like the longest file, most-used import, or similar
    /// named quantities.
    public struct Stat: Codable {
        /// Name of the statistic
        public var name: String
        /// Value of the statistic
        public var value: Int
    }

    /// `Scan` groups general scan-related statistics for a project analysis.
    /// 
    /// This structure encapsulates key metrics collected during the initial
    /// source scanning stage, providing a high-level overview of the files
    /// and codebase size. Example statistics include total file count, total
    /// lines of code, and records for the longest file or type.
    ///
    /// - Properties:
    ///   - scannedFiles: The total number of files that were scanned in the analysis.
    ///   - totalLinesOfCode: The sum of all lines of code in the scanned files, including whitespace and comments.
    ///   - totalStrippedLinesOfCode: The count of lines of code after stripping out blank lines and comments.
    ///   - longestFile: An optional statistic describing the file with the greatest number of lines.
    ///   - longestType: An optional statistic describing the type (such as class, struct, or enum) with the most lines.
    public struct Scan: Codable {
        /// Number of scanned files
        public var scannedFiles: Int
        /// Total lines of code
        public var totalLinesOfCode: Int
        /// Total stripped lines of code
        public var totalStrippedLinesOfCode: Int
        /// Longest file name and length
        public var longestFile: Stat?
        /// Longest type name and length 
        public var longestType: Stat?
    }

    /// `Object` groups statistics related to Swift object constructs found in the scanned project.
    ///
    /// This structure records the count of various Swift type declarations, providing insight into
    /// the distribution and usage of common code constructs within the analyzed codebase. These metrics
    /// help reveal architectural and stylistic patterns, such as prevalence of structs versus classes,
    /// or the extent of protocol-oriented design.
    ///
    /// - Properties:
    ///   - structs: The total number of `struct` declarations discovered across all scanned files.
    ///   - classes: The total number of `class` declarations discovered.
    ///   - enums: The total number of `enum` declarations discovered.
    ///   - protocols: The total number of `protocol` declarations discovered.
    ///   - extensions: The total number of `extension` blocks discovered, regardless of the type they extend.
    public struct Object: Codable {
        /// Number of structs
        public var structs: Int
        /// Number of classes
        public var classes: Int
        /// Number of enums
        public var enums: Int
        /// Number of protocols
        public var protocols: Int
        /// Number of extensions
        public var extensions: Int
    }

    /// Scan statistics
    public var scanStats: Scan
    /// Object statistics
    public var objects: Object
    /// Import statistics
    public var imports: [Stat]
    /// Inheritance statistics
    public var inheritances: [Stat]
}
