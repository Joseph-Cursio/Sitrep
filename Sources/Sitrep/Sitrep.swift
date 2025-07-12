//
//  Sitrep.swift
//  ArgumentParser
//
//  Created by Yume on 2020/3/10.
//

import ArgumentParser
import Foundation
import SitrepCore

/// The entry point for the Sitrep command-line tool.
///
/// This structure defines all command-line options and flags for Sitrep, a reporting utility using ArgumentParser.
/// It configures how configuration files are loaded, output formats, and other key behaviors for the tool.
///
/// - Configuration file path: Specify with `--config` or `-c` to override the default `.sitrep.yml` path.
/// - Output format: Select the report format using `--format` or `-f`, supporting various values defined by `Scan.ReportType`.
/// - Show info: Use the `--info` or `-i` flag to print current configuration and scan path before exiting.
/// - Project path: Specify the project directory with `--path` or `-p`; defaults to the current directory.
///
/// Usage:
/// - When run, Sitrep loads the configuration file if present, or uses default settings.
/// - If the info flag is provided, it prints configuration details and exits.
/// - Otherwise, it scans the given directory and outputs a report in the specified format.
@main
struct Sitrep: ParsableCommand {
    @Option(name: [.short, .customLong("config")], help: "The path of `.sitrep.yml`.")
    var configurationPath: String?

    @Option(name: .shortAndLong, help: "The report format \(Scan.ReportType.args).")
    var format: Scan.ReportType = .text

    @Flag(name: [.customShort("i"), .customLong("info")], help: "Prints configuration information then exits.")
    var showInfo = false

    @Option(name: .shortAndLong, help: "The path of your project.")
    var path = FileManager.default.currentDirectoryPath

    /// Executes the Sitrep command-line tool based on parsed options.
    ///
    /// This method determines how to process the user's request by loading the configuration file,
    /// handling the info flag, and performing a scan if needed.
    ///
    /// - Loads configuration from a provided path (`--config`/`-c`) or defaults to `.sitrep.yml` in the project directory.
    /// - If the info flag (`--info`/`-i`) is set, prints the configuration file path, current settings, and the scan path, then exits.
    /// - Otherwise, runs the scanner on the provided or default path, using the chosen output format and configuration.
    ///
    /// - Throws: An error if the configuration file cannot be parsed or loaded.
    func run() throws {
        let configurationPath = self.configurationPath ?? self.path + "/.sitrep.yml"
        let configuration: Configuration

        if FileManager.default.fileExists(atPath: configurationPath) {
            configuration = try Configuration.parse(configurationPath)
        } else {
            configuration = Configuration.default
        }

        if showInfo {
            print("""
                Configuration file: \(configurationPath)
                Active settings: \(configuration)
                Scan path: \(path)
                """)
        } else {
            let url = URL(fileURLWithPath: path)
            let app = Scan(rootURL: url)
            app.run(reportType: self.format, configuration: configuration)
        }
    }
}
