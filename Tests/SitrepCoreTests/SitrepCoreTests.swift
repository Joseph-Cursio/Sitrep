@testable import SitrepCore
import XCTest
import class Foundation.Bundle
#if canImport(SwiftSyntax)
import SwiftSyntax
#endif
#if canImport(SwiftSyntaxParser)
import SwiftSyntaxParser
#endif

/// `SitrepCoreTests` is a comprehensive test suite for validating the core functionality of the SitrepCore module,
/// which provides Swift source code analysis, statistics, and reporting. This suite covers the detection and parsing 
/// of Swift constructs (such as classes, structs, enums, protocols, and extensions), import statement collation, 
/// handling of file system scanning, exclusion logic, encoding, and reporting. Tests ensure the system correctly 
/// identifies code features, counts types and imports, manages file input and exclusion, and produces accurate 
/// textual and JSON reports. Many tests assert robust error handling and correct logic for edge cases, such as 
/// missing or invalid files and configuration-driven exclusion. Some tests also validate correct handling of Swift 
/// syntax manipulation, for example ensuring comments are properly stripped when counting lines. 
///
/// This suite is essential for maintaining the reliability and correctness of the SitrepCore implementation over time.
final class SitrepCoreTests: XCTestCase {
    let testClass = "class ViewController: UIViewController { }"
    let testStruct = "struct ContentView: View { }"
    let testEnum = "enum Direction: CaseIterable { case north, south, east, west }"
    let testProtocol = "protocol Testing: Codable { }"
    let testExtension = "extension User: Codable { }"
    let testImports = "import Battlestar\nimport StarTrek\nimport StarWars"
    let badURL = URL(fileURLWithPath: "/Sitrep_ThisWillNeverWorkNuhUh")

    var inputs: URL {
        var result = URL(fileURLWithPath: #file)
        result.deleteLastPathComponent()
        result.appendPathComponent("Inputs")
        return result
    }

    /// Returns the URL for a given input file located within the test Inputs directory.
    ///
    /// - Parameter file: The name of the input file to retrieve.
    /// - Returns: The URL corresponding to the specified input file within the Inputs directory.
    /// - Throws: An error if the URL cannot be constructed.
    func getInput(_ file: String) throws -> URL {
        inputs.appendingPathComponent(file)
    }

    /// Tests detection of a class declaration in Swift source code.
    ///
    /// This test creates a `VisitedFile` instance from a sample class source string,
    /// then asserts that the root node contains exactly one detected type.
    /// It further checks that the detected type is of kind `.class`, has the correct
    /// name ("ViewController"), and inherits from the expected superclass ("UIViewController").
    /// The test will fail if the class is not correctly identified or parsed by the system.
    func testClassDetection() throws {
        let file = try VisitedFile(sourceCode: testClass)

        XCTAssertEqual(file.results.rootNode.swiftSourceTypes.count, 1)

        if let testObject = file.results.rootNode.swiftSourceTypes.first {
            XCTAssertEqual(testObject.type, .class)
            XCTAssertEqual(testObject.name, "ViewController")
            XCTAssertEqual(testObject.inheritance.first, "UIViewController")
            XCTAssertEqual(testObject.inheritance.count, 1)
        } else {
            XCTFail("Failed to read the test object.")
        }
    }

    /// Tests detection of a struct declaration in Swift source code.
    ///
    /// This test creates a `VisitedFile` instance from a sample struct source string,
    /// then asserts that the root node contains exactly one detected type.
    /// It further checks that the detected type is of kind `.struct`, has the correct
    /// name ("ContentView"), and inherits from the expected protocol ("View").
    /// The test will fail if the struct is not correctly identified or parsed by the system.
    func testStructDetection() throws {
        let file = try VisitedFile(sourceCode: testStruct)

        XCTAssertEqual(file.results.rootNode.swiftSourceTypes.count, 1)

        if let testObject = file.results.rootNode.swiftSourceTypes.first {
            XCTAssertEqual(testObject.type, .struct)
            XCTAssertEqual(testObject.name, "ContentView")
            XCTAssertEqual(testObject.inheritance.first, "View")
            XCTAssertEqual(testObject.inheritance.count, 1)
        } else {
            XCTFail("Failed to read the test object.")
        }
    }

    /// Tests detection of an enum declaration in Swift source code.
    ///
    /// This test creates a `VisitedFile` instance from a sample enum source string,
    /// then asserts that the root node contains exactly one detected type.
    /// It further checks that the detected type is of kind `.enum`, has the correct
    /// name ("Direction"), and inherits from the expected protocol ("CaseIterable").
    /// The test also verifies that the detected enum contains four cases and that
    /// the first case is named "north".
    ///
    /// The test will fail if the enum is not correctly identified, if the number of
    /// cases does not match the expectation, or if any property does not match the
    /// expected values, indicating a problem with the enum parsing logic.
    func testEnumDetection() throws {
        let file = try VisitedFile(sourceCode: testEnum)

        XCTAssertEqual(file.results.rootNode.swiftSourceTypes.count, 1)

        if let testObject = file.results.rootNode.swiftSourceTypes.first {
            XCTAssertEqual(testObject.type, .enum)
            XCTAssertEqual(testObject.name, "Direction")
            XCTAssertEqual(testObject.inheritance.first, "CaseIterable")
            XCTAssertEqual(testObject.inheritance.count, 1)
            XCTAssertEqual(testObject.swiftSourceEnumCases.count, 4)
            XCTAssertEqual(testObject.swiftSourceEnumCases.first, "north")
        } else {
            XCTFail("Failed to read the test object.")
        }
    }

    /// Tests whether the parser correctly detects a protocol declaration in Swift source code.
    ///
    /// This test creates a `VisitedFile` instance from a sample protocol source string,
    /// then asserts that the root node contains exactly one detected type.
    /// It further checks that the detected type is of kind `.protocol`, has the correct
    /// name ("Testing"), and inherits from the expected protocol ("Codable").
    /// The test will fail if the protocol is not correctly identified or parsed by the system.
    func testProtocolDetection() throws {
        let file = try VisitedFile(sourceCode: testProtocol)

        XCTAssertEqual(file.results.rootNode.swiftSourceTypes.count, 1)

        if let testObject = file.results.rootNode.swiftSourceTypes.first {
            XCTAssertEqual(testObject.type, .protocol)
            XCTAssertEqual(testObject.name, "Testing")
            XCTAssertEqual(testObject.inheritance.first, "Codable")
            XCTAssertEqual(testObject.inheritance.count, 1)
        } else {
            XCTFail("Failed to read the test object.")
        }
    }

    /// Tests whether the parser correctly detects an extension declaration in Swift source code.
    ///
    /// This test creates a `VisitedFile` instance from a sample extension source string,
    /// then asserts that the root node contains exactly one detected type.
    /// It further checks that the detected type is of kind `.extension`, has the correct
    /// name ("User"), and inherits from the expected protocol ("Codable").
    /// The test will fail if the extension is not correctly identified or parsed by the system.
    func testExtensionDetection() throws {
        let file = try VisitedFile(sourceCode: testExtension)

        XCTAssertEqual(file.results.rootNode.swiftSourceTypes.count, 1)

        if let testObject = file.results.rootNode.swiftSourceTypes.first {
            XCTAssertEqual(testObject.type, .extension)
            XCTAssertEqual(testObject.name, "User")
            XCTAssertEqual(testObject.inheritance.first, "Codable")
            XCTAssertEqual(testObject.inheritance.count, 1)
        } else {
            XCTFail("Failed to read the test object.")
        }
    }

    /// Tests the detection of import statements in Swift source code.
    ///
    /// This test creates a `VisitedFile` instance from a sample Swift source string containing three import statements.
    /// It then asserts that the parser correctly detects all three import statements.
    /// The test will fail if the number of detected imports does not match the expected value,
    /// indicating a problem with the import detection logic.
    func testImportDetection() throws {
        let file = try VisitedFile(sourceCode: testImports)
        XCTAssertEqual(file.results.imports.count, 3)
    }

    /// Tests the line counting functionality for parsed Swift source files.
    ///
    /// This test loads a Swift source file named "nesting.swift" from the test Inputs directory,
    /// parses it into a `VisitedFile` instance, and then checks the line counts for both the original file
    /// (`body.lines.count`) and the stripped version (with comments removed, `strippedBody.lines.count`).
    ///
    /// The test asserts that the original file has exactly 32 lines and the stripped file has 23 lines.
    /// If the line counts differ from these values, the test will fail, indicating a problem with the
    /// line counting or comment stripping logic in the `VisitedFile` implementation.
    func testLineCounting() throws {
        let input = try getInput("nesting.swift")
        let file = try VisitedFile(url: input)

        XCTAssertEqual(file.results.body.lines.count, 32)
        XCTAssertEqual(file.results.strippedBody.lines.count, 23)
    }

    /// Tests the detection of Swift source files in the test input directory.
    ///
    /// This test initializes a `Scan` instance using the `inputs` directory containing test Swift files.
    /// It then calls `detectFiles()` to discover all Swift files within this directory.
    /// The test asserts that exactly 10 files are detected, ensuring the file scanning logic
    /// correctly identifies all relevant files. If the detected file count differs from the expected
    /// value, the test will fail, indicating an issue with the file detection mechanism.
    func testFileScanning() throws {
        let app = Scan(rootURL: inputs)
        let files = app.detectFiles()

        XCTAssertEqual(files.count, 10)
    }

    /// Tests the behavior of the file scanning process when provided with an invalid directory URL.
    ///
    /// This test creates a `Scan` instance using a known invalid `badURL`, which does not correspond to a real directory.
    /// It then calls `detectFiles()` to attempt to discover Swift files in this non-existent location.
    /// The test asserts that the resulting file count is zero, confirming that the scan correctly handles
    /// invalid or missing directories by not reporting any files found.
    /// This ensures robust error handling for cases where the input directory cannot be accessed.
    func testBadFileScanning() throws {
        let app = Scan(rootURL: badURL)
        let files = app.detectFiles()
        XCTAssertEqual(files.count, 0)
    }

    /// Tests the parsing behavior when given an invalid file URL.
    ///
    /// This test creates a `Scan` instance with a known invalid file URL (`badURL`)
    /// and attempts to parse that file. It asserts that no files are parsed successfully
    /// (`parseResult.successful.count` is 0) and that exactly one failure is recorded
    /// (`parseResult.failures.count` is 1). This ensures the parser correctly handles
    /// unreadable or missing files and reports failures as expected.
    func testBadFileParsing() throws {
        let app = Scan(rootURL: badURL)
        let parseResult = app.parse(files: [badURL])
        XCTAssertEqual(parseResult.successful.count, 0)
        XCTAssertEqual(parseResult.failures.count, 1)
    }

    /// Tests the total file count detected by the scanning process.
    ///
    /// This test initializes a `Scan` instance using the `inputs` directory,
    /// runs the scan without generating a report, and verifies that the
    /// number of detected files is exactly 10 and that there are no failures.
    ///
    /// The test ensures the scan system properly detects all input files and
    /// processes them without errors. If the file count or the number of
    /// failures does not match the expected values, the test will fail,
    /// indicating a problem with file discovery or error handling.
    func testFileCounts() throws {
        let app = Scan(rootURL: inputs)
        let (_, files, failures) = app.run(creatingReport: false)

        XCTAssertEqual(files.count, 10)
        XCTAssertEqual(failures.count, 0)
    }

    /// Tests the collation and counting of various Swift type declarations (classes, structs, enums, protocols, extensions)
    /// across all scanned Swift files in the test Inputs directory.
    ///
    /// This test performs the following steps:
    /// 1. Initializes a `Scan` instance pointed at the inputs directory.
    /// 2. Runs the scan to collect results, files, and failures.
    /// 3. Asserts that the system correctly counts:
    ///    - 4 classes
    ///    - 3 structs
    ///    - 1 enum
    ///    - 4 protocols
    ///    - 2 extensions
    ///
    /// The test ensures that the collation logic for aggregating and counting different Swift type declarations
    /// is accurate and matches the expected values based on the contents of the test inputs.
    /// It will fail if any of the detected counts do not match, indicating a parsing or collation issue.
    func testCollationTypeCounts() throws {
        let app = Scan(rootURL: inputs)
        let (results, _, _) = app.run(creatingReport: false)

        XCTAssertEqual(results.classes.count, 4)
        XCTAssertEqual(results.structs.count, 3)
        XCTAssertEqual(results.enums.count, 1)
        XCTAssertEqual(results.protocols.count, 4)
        XCTAssertEqual(results.extensions.count, 2)
    }

    /// Tests the collation and counting of import statements across scanned Swift files.
    ///
    /// This test performs the following steps:
    /// 1. Initializes a `Scan` instance pointed at the inputs directory.
    /// 2. Runs the scan to collect results, files, and failures.
    /// 3. Asserts that the number of files importing "UIKit" is 2.
    /// 4. Asserts that the number of files importing "SwiftUI" is 3.
    ///
    /// The test ensures that the system correctly aggregates and counts import
    /// statements from all scanned files, verifying the accuracy of import collation.
    /// The test will fail if the detected counts for "UIKit" or "SwiftUI" do not match
    /// the expected values, indicating an issue with import statement aggregation.
    func testCollationImports() throws {
        let app = Scan(rootURL: inputs)
        let (results, _, _) = app.run(creatingReport: false)

        XCTAssertEqual(results.imports.count(for: "UIKit"), 2)
        XCTAssertEqual(results.imports.count(for: "SwiftUI"), 3)
    }

    /// Tests the detection and counting of specific UIKit and SwiftUI type inheritances in scanned Swift files.
    ///
    /// This test performs the following steps:
    /// 1. Runs a scan over all input files in the test Inputs directory.
    /// 2. Collates results, including counts for types inheriting from UIKit's `UIViewController`, `UIView`, and SwiftUI's `View`.
    /// 3. Asserts that the number of `uiKitViewControllerCount` is 2, meaning two types inherit from `UIViewController`.
    /// 4. Asserts that the number of `uiKitViewCount` is 0, meaning no types inherit from `UIView`.
    /// 5. Asserts that the number of `swiftUIViewCount` is 1, meaning one type inherits from SwiftUI's `View`.
    ///
    /// The test will fail if any of these counts do not match the expected values, indicating an issue with the inheritance detection logic.
    func testSpecificInheritances() throws {
        let app = Scan(rootURL: inputs)
        let (results, _, _) = app.run(creatingReport: false)

        XCTAssertEqual(results.uiKitViewControllerCount, 2)
        XCTAssertEqual(results.uiKitViewCount, 0)
        XCTAssertEqual(results.swiftUIViewCount, 1)
    }

    /// Tests the encoding of a Swift source file to JSON.
    ///
    /// This test performs the following steps:
    /// 1. Loads an input Swift file named "class.swift" from the test Inputs directory.
    /// 2. Parses the file into a `VisitedFile` instance representing the Swift source.
    /// 3. Calls `debugPrint()` on the `VisitedFile` instance to generate a JSON representation of the parsed file.
    ///
    /// 4. Asserts that the resulting JSON string is exactly 2305 characters long.
    /// jdc says the character count changed because I've renamed some variables
    ///
    /// The test will fail if the encoded JSON string does not match the expected character count,
    /// indicating a change in encoding logic, the test file contents, or the debug formatting of the `File`.
    func testEncoding() throws {
        let input = try getInput("class.swift")
        let file = try VisitedFile(url: input)
        let json = try file.debugPrint()
        XCTAssertEqual(json.count, 2305)
    }

    /// Tests the generation of a text report from scanned Swift files.
    ///
    /// This test performs the following steps:
    /// 1. Initializes a `Scan` instance pointed at the inputs directory.
    /// 2. Detects all Swift files within the directory.
    /// 3. Parses the detected files and collates the results.
    /// 4. Generates a text report string using `createTextReport`.
    /// 5. Asserts that the generated report contains the substring "SITREP".
    ///
    /// The test will fail if the report does not contain "SITREP",
    /// which indicates an issue with the text report generation logic or output format.
    func testTextReportGeneration() throws {
        let app = Scan(rootURL: inputs)
        let detectedFiles = app.detectFiles()
        let (scannedFiles, failures) = app.parse(files: detectedFiles)
        let results = app.collate(scannedFiles)
        let report = app.createTextReport(for: results, files: scannedFiles, failures: failures)

        XCTAssertTrue(report.contains("SITREP"))
    }

    /// Tests the generation and decoding of a JSON report from scanned Swift files.
    ///
    /// This test performs the following steps:
    /// 1. Initializes a `Scan` instance pointed at the inputs directory.
    /// 2. Detects all Swift files within the directory.
    /// 3. Parses the detected files and collates the results.
    /// 4. Generates a JSON report string using `createJSONReport`.
    /// 5. Asserts that the generated string can be converted to UTF-8 data.
    /// 6. Attempts to decode the resulting data into a `Report` object to ensure
    ///    the report is both valid JSON and matches the expected schema.
    ///
    /// The test will fail if the report cannot be converted to data, or if decoding
    /// fails, indicating a problem with the report generation or data structure.
    func testJSONReportGeneration() throws {
        let app = Scan(rootURL: inputs)
        let detectedFiles = app.detectFiles()
        let (scannedFiles, failures) = app.parse(files: detectedFiles)
        let results = app.collate(scannedFiles)
        let report = app.createJSONReport(for: results, files: scannedFiles, failures: failures)

        guard let data = report.data(using: .utf8) else {
            XCTFail("Could not convert report string to data.")
            return
        }
        _ = try JSONDecoder().decode(Report.self, from: data)
    }

    /// Tests that the `BodyStripper` removes comments from Swift source code.
    ///
    /// This test parses a Swift source file, applies the `BodyStripper` visitor to remove comments,
    /// and then verifies that the resulting source has the expected number of lines (7).
    ///
    /// The test will fail if the number of lines after stripping comments does not match the expectation,
    /// indicating that comments were not properly removed from the source code.
    func testBodyStripperRemovedComments() throws {
        let parsedBody = try SyntaxParser.parse(getInput("spacing.swift"))
        let strippedBody = BodyStripper().visit(parsedBody)
        let sourceLines = "\(strippedBody)".removingDuplicateLineBreaks()
        XCTAssertEqual(sourceLines.lines.count, 7)
    }

    /// Tests the creation of a scan report when the `creatingReport` flag is enabled.
    ///
    /// This test initializes a `Scan` instance with the input directory and runs it with
    /// `creatingReport` set to `true`. It asserts that the number of detected files matches
    /// the expected count (10) and that there are no failures during the scan process.
    /// The test ensures that enabling report creation does not affect the scan's ability
    /// to correctly detect and process all input files without errors.
    ///
    /// The test will fail if the file count or the number of failures do not match the
    /// expected values, indicating an issue with the report generation or scan logic.
    func testCreatingReport() throws {
        let app = Scan(rootURL: inputs)
        let (_, files, failures) = app.run(creatingReport: true)

        XCTAssertEqual(files.count, 10)
        XCTAssertEqual(failures.count, 0)
    }

    /// Tests the calculation of the longest type in parsed Swift source files.
    ///
    /// This test runs a scan over all input files and verifies that the
    /// computed `longestType` and its corresponding `longestTypeLength`
    /// match the expected values. According to the associated issue, code
    /// within extensions should be counted towards the length of the type
    /// they extend. This ensures that the analysis tool properly attributes
    /// lines of code within extensions to their original types.
    ///
    /// The test asserts that the longest type is named "Foobar" and that its
    /// total length, including code contributed by extensions, is 45 lines.
    /// If the analysis tool does not attribute extension code correctly or
    /// miscalculates the length, the test will fail.
    func testLongestType() throws {
        let app = Scan(rootURL: inputs)
        let (results, _, _) = app.run(creatingReport: false)

        // Code in extensions should count towards the length of the type they're extending.
        // https://github.com/twostraws/Sitrep/issues/1
        XCTAssertEqual(results.longestType?.name, "Foobar")
        XCTAssertEqual(results.longestTypeLength, 45)
    }

    /// Tests the exclusion of files from scanning using a configuration.
    ///
    /// This test verifies that files and directories specified in the `excluded` list
    /// of the `Configuration` are correctly ignored during the scan. It runs the scan
    /// with a configuration that excludes the "IgnoredDirectory", and asserts that
    /// the resulting file count is 9 (instead of 10), confirming that the exclusion
    /// took effect as expected.
    ///
    /// The test fails if the file count does not match the expected number after exclusion.
    func testIgnoredFiles() {
        let app = Scan(rootURL: inputs)
        let config = Configuration(excluded: ["IgnoredDirectory"])
        let (_, files, _) = app.run(reportType: .json, configuration: config)

        XCTAssertEqual(files.count, 9, "There should be 9 files in all test inputs, because IgnoredDirectory should be excluded.")
    }

    static var allTests = [
        ("testClassDetection", testClassDetection),
        ("testStructDetection", testStructDetection),
        ("testEnumDetection", testEnumDetection),
        ("testProtocolDetection", testProtocolDetection),
        ("testExtensionDetection", testExtensionDetection),
        ("testImportDetection", testImportDetection),
        ("testLineCounting", testLineCounting),
        ("testFileScanning", testFileScanning),
        ("testBadFileScanning", testBadFileScanning),
        ("testBadFileParsing", testBadFileParsing),
        ("testFileCounts", testFileCounts),
        ("testCollationTypeCounts", testCollationTypeCounts),
        ("testCollationImports", testCollationImports),
        ("testCollationImports", testCollationImports),
        ("testSpecificInheritances", testSpecificInheritances),
        ("testEncoding", testEncoding),
        ("testTextReportGeneration", testTextReportGeneration),
        ("testJSONReportGeneration", testJSONReportGeneration),
        ("testBodyStripperRemovedComments", testBodyStripperRemovedComments),
        ("testCreatingReport", testCreatingReport),
        ("testLongestType", testLongestType),
        ("testIgnoredFiles", testIgnoredFiles)
    ]
}
