//
// Scan.swift
// Part of Sitrep, a tool for analyzing Swift projects.
//
// Copyright (c) 2020 Hacking with Swift
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See LICENSE for license information
//

import Foundation
import ArgumentParser

/// `Scan` is the main structure responsible for orchestrating project analysis in Sitrep.
///
/// This structure encapsulates the scanning process, including file discovery, parsing, result collation,
/// and formatted report generation. It operates on a given root directory URL, scanning for Swift source files,
/// analyzing their structure, and producing textual or JSON summaries of key statistics and code metrics.
///
/**
 Responsibilities:
 - Discover all Swift files within a directory tree, respecting configured exclusions.
 - Parse each file to extract type, import, and structure information.
 - Aggregate statistics such as counts of structs, classes, enums, protocols, and extensions.
 - Identify metrics like the longest file and type, total lines of code, and source lines of code.
 - Produce reports summarizing these findings in either plain text or JSON formats.
 
 Usage:
 Initialize a `Scan` instance with a project root URL, then call `run()` to perform a scan and generate a report.
 The process can be customized with output format and configuration options.
 */
public struct Scan {
    /// The URL that was scanned in this run
    let rootURL: URL

    public enum ReportType: String, ExpressibleByArgument, CaseIterable {
        /// simple text output
        case text
        /// formatted json output
        case json

        public init?(argument: String) {
            guard let format = Self(rawValue: argument) else { return nil }
            self = format
        }

        public static var args: String {
            let args = Self.allCases.map {
                $0.rawValue
            }.joined(separator: "|")

            return "[\(args)]"
        }
    }

    /// Creates an app instance from a URL to a project directory
    public init(rootURL: URL) {
        self.rootURL = rootURL
    }

    /// Performs a full analysis of the project at the root URL.
    ///
    /// This method orchestrates the complete scan process for the Swift project located at the provided `rootURL`. It discovers Swift files, parses them to extract structural information, aggregates relevant statistics, and optionally generates a formatted report in either plain text or JSON.
    ///
    /// - Parameters:
    ///   - creatingReport: A Boolean value indicating whether to generate and print a report after scanning.
    ///   - reportType: The desired output format for the report (`.text` or `.json`). Defaults to `.text`.
    ///   - configuration: A `Configuration` instance specifying any custom scanning parameters such as excluded paths. Defaults to the standard configuration.
    /// - Returns: A tuple containing the aggregated `Results`, the list of detected file URLs, and any file URLs that could not be parsed successfully.
    ///
    /// The process includes:
    /// - Discovering all Swift files under the root URL, respecting exclusion settings.
    /// - Parsing each file to extract type, structure, and import details.
    /// - Aggregating results, including type counts and line metrics.
    /// - Generating and printing the report if `creatingReport` is `true`.
    @discardableResult
    public func run(creatingReport: Bool = true,
                    reportType: ReportType = .text,
                    configuration: Configuration = Configuration.default) -> (results: Results, files: [URL], failures: [URL]) {
        let detectedFiles = detectFiles(excludedPath: configuration.excludedPath(path: rootURL.path))
        let (scannedFiles, failures) = parse(files: detectedFiles)
        let results = collate(scannedFiles)

        if creatingReport {
            switch reportType {
            case .text:
                let report = createTextReport(for: results, files: scannedFiles, failures: failures)
                print(report)
            case .json:
                let report = createJSONReport(for: results, files: scannedFiles, failures: failures)
                print(report)
            }
        }

        return (results, detectedFiles, failures)
    }

    /// Discovers all Swift source files within the project directory tree, optionally excluding specified paths.
    ///
    /// This method recursively enumerates all files under the `rootURL` directory, filtering for files with a `.swift` extension.
    /// Paths listed in the `excludedPath` array are omitted from the search. Only regular files (not directories) are included.
    ///
    /// - Parameter excludedPath: An array of directory paths to exclude from scanning. Each string should represent a path relative to the root directory.
    /// - Returns: An array of URLs corresponding to the detected Swift source files that are not excluded.
    public func detectFiles(excludedPath: [String] = []) -> [URL] {
        let fileManager = FileManager.default
        let enumerator = fileManager.enumerator(at: rootURL, includingPropertiesForKeys: nil)

        var detectedFiles = [URL]()

        while let objectURL = enumerator?.nextObject() as? URL {
            guard objectURL.hasDirectoryPath == false else { continue }

            let isExcluded = excludedPath.contains { path in
                objectURL.deletingLastPathComponent().relativePath.hasPrefix(path)
            }

            guard isExcluded == false else { continue }

            if objectURL.pathExtension == "swift" {
                detectedFiles.append(objectURL)
            }
        }

        return detectedFiles
    }

    /// Attempts to parse the provided list of Swift source files into `VisitedFile` instances.
    ///
    /// This method iterates over the supplied array of file URLs, attempting to initialize a `VisitedFile` object for each.
    /// Successfully parsed files are collected in the returned `successful` array, while any files that could not be
    /// parsed (due to errors such as file corruption or invalid Swift source) are added to the `failures` array.
    ///
    /// - Parameter files: An array of `URL` objects pointing to Swift source files to be parsed.
    /// - Returns: A tuple containing two arrays:
    ///   - `successful`: The list of successfully parsed `VisitedFile` objects.
    ///   - `failures`: The list of file URLs that could not be parsed.
    public func parse(files: [URL]) -> (successful: [VisitedFile], failures: [URL]) {
        var scannedFiles = [VisitedFile]()
        var failures = [URL]()

        for file in files {
            if let file = try? VisitedFile(url: file) {
                scannedFiles.append(file)
            } else {
                failures.append(file)
            }
        }

        return (scannedFiles, failures)
    }

    public func collate(_ scannedFiles: [VisitedFile]) -> Results {
        var results = Results(files: scannedFiles)

        var allTypesAndLength = [String: Int]()
        var allTypesByName = [String: SwiftSourceType]()

        for file in scannedFiles {
            // order all our swiftSourceTypes by what they are
            for item in file.results.rootNode.swiftSourceTypes {
                let name = item.name
                let typeLength = item.strippedBody.lines.count

                allTypesAndLength[name, default: 0] += typeLength
                allTypesByName[name] = item

                if item.type == .class {
                    results.classes.append(item)
                } else if item.type == .struct {
                    results.structs.append(item)
                } else if item.type == .enum {
                    results.enums.append(item)
                } else if item.type == .protocol {
                    results.protocols.append(item)
                } else if item.type == .extension {
                    results.extensions.append(item)
                }
            }

            // bring all imports together from all files
            results.imports.addObjects(from: file.results.imports)

            // keep track of the total code from all files
            results.totalCode += file.results.body
            results.totalStrippedCode += file.results.strippedBody

            // figure out the longest file
            let fileLength = file.results.strippedBody.lines.count

            if fileLength > results.longestFileLength {
                results.longestFile = file
                results.longestFileLength = fileLength
            }
        }

        // find the longest type and its length
        if let longestMatch = allTypesAndLength.max(by: { $0.value < $1.value }) {
            results.longestTypeLength = longestMatch.value
            results.longestType = allTypesByName[longestMatch.key]!
        }

        return results
    }

    /// Creates a report object from the scan results
    public func createReport(for results: Results, files: [VisitedFile], failures: [URL]) -> Report {
        let imports = results.imports
            .allObjects
            .sorted { first, second in results.imports.count(for: first) > results.imports.count(for: second) }
            .compactMap { value -> Report.Stat? in
                guard let name = value as? String else {
                    return nil
                }
                
                return .init(name: name, value: results.imports.count(for: name))
            }

        let inheritances = [
            Report.Stat(name: "UIViewController", value: results.uiKitViewControllerCount),
            Report.Stat(name: "UIView", value: results.uiKitViewCount),
            Report.Stat(name: "SwiftUI.View", value: results.swiftUIViewCount)
        ]

        var longestFileStat: Report.Stat?

        if let longestFile = results.longestFile?.url?.lastPathComponent {
            longestFileStat = .init(name: longestFile, value: results.longestFileLength)
        }

        var longestTypeStat: Report.Stat?

        if let longestType = results.longestType?.name {
            longestTypeStat = .init(name: longestType, value: results.longestTypeLength)
        }

        return .init(scanStats: .init(scannedFiles: files.count,
                                      totalLinesOfCode: results.totalLinesOfCode,
                                      totalStrippedLinesOfCode: results.totalStrippedLinesOfCode,
                                      longestFile: longestFileStat,
                                      longestType: longestTypeStat),
                     objects: .init(structs: results.structs.count,
                                    classes: results.classes.count,
                                    enums: results.enums.count,
                                    protocols: results.protocols.count,
                                    extensions: results.extensions.count),
                     imports: imports,
                     inheritances: inheritances)
    }

    /// Prints out the report for a set of files in a pretty printed JSON format
    func createJSONReport(for results: Results, files: [VisitedFile], failures: [URL]) -> String {
        let report = self.createReport(for: results, files: files, failures: failures)

        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted

        guard let data = try? encoder.encode(report), let string = String(data: data, encoding: .utf8) else {
            return "[Error] Could not encode JSON data."
        }

        return string
    }

    /// Prints out the report for a set of files
    func createTextReport(for results: Results, files: [VisitedFile], failures: [URL]) -> String {
        let report = self.createReport(for: results, files: files, failures: failures)

        var output = ["SITREP"]
        output.append("------")
        output.append("")
        output.append("Overview")
        output.append("   Files scanned: \(report.scanStats.scannedFiles)")
        output.append("   Structs: \(report.objects.structs)")
        output.append("   Classes: \(report.objects.classes)")
        output.append("   Enums: \(report.objects.enums)")
        output.append("   Protocols: \(report.objects.protocols)")
        output.append("   Extensions: \(report.objects.extensions)")

        output.append("")

        output.append("Sizes")
        output.append("   Total lines of code: \(report.scanStats.totalLinesOfCode)")
        output.append("   Source lines of code: \(report.scanStats.totalStrippedLinesOfCode)")

        if let longestFile = report.scanStats.longestFile {
            output.append("   Longest file: \(longestFile.name) (\(longestFile.value) source lines)")
        }

        if let longestType = report.scanStats.longestType {
            output.append("   Longest type: \(longestType.name) (\(longestType.value) source lines)")
        }

        let imports = report.imports.map { "\($0.name) (\($0.value))" }.joined(separator: ", ")

        output.append("")
        output.append("Structure")
        output.append("   Imports: \(imports)")
        output.append("   UIKit View Controllers: \(results.uiKitViewControllerCount)")
        output.append("   UIKit Views: \(results.uiKitViewCount)")
        output.append("   SwiftUI Views: \(results.swiftUIViewCount)")
        output.append("")

        return output.joined(separator: "\n")
    }
}
