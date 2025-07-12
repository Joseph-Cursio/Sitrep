import Foundation
import Yams

/// Represents the application's configuration, encapsulating all configurable values
/// and their defaults. The configuration is typically loaded from a YAML file and
/// provides information such as which file paths should be excluded from processing.
///
/// - Note: The configuration includes both user-defined and default values.
/// - SeeAlso: `YAMLDecoder` for decoding from YAML files.
public struct Configuration: Codable {
    private let excluded: [String]

    public static let `default`: Configuration = .init(
        excluded: []
    )

    /// Initializes a new `Configuration` with the specified list of excluded paths or file patterns.
    ///
    /// - Parameter excluded: An array of `String` values representing relative paths or file patterns
    ///   that should be excluded from processing. If empty, no files or directories are excluded by default.
    ///
    /// - Note: This initializer is intended for programmatically constructing a configuration instance,
    ///   typically in code or for testing purposes. For decoding from external sources (such as YAML),
    ///   use the initializer conforming to `Decodable`.
    public init(excluded: [String]) {
        self.excluded = excluded
    }

    /// Initializes a new `Configuration` instance by decoding from the given decoder.
    ///
    /// This initializer is used during the process of decoding a `Configuration` from external
    /// representations, such as YAML or JSON. It attempts to decode the `excluded` property from
    /// the external source. If the `excluded` key is missing or its value is `null`, the property
    /// defaults to an empty array, meaning no files or directories are excluded.
    ///
    /// - Parameter decoder: The decoder to read data from.
    /// - Throws: An error if reading from the decoder fails, or if the data read is corrupted or invalid.
    ///
    /// - Note: This initializer is automatically called when using `YAMLDecoder` or similar
    ///   decoders to instantiate a `Configuration` from serialized data.
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let excluded = try values.decode([String]?.self, forKey: .excluded)
        self.excluded = excluded ?? []
    }

    /// Returns an array of absolute exclusion paths by prepending the specified root path
    /// to each entry in the configuration's `excluded` list.
    ///
    /// This method is useful for resolving relative exclusion paths or file patterns (as defined
    /// in the configuration) into absolute paths, based on a given root directory. The resulting
    /// array can be used to efficiently filter or ignore files and directories during processing.
    ///
    /// - Parameter path: The root directory path to prepend to each excluded relative path or pattern.
    /// - Returns: An array of absolute exclusion paths, each corresponding to an entry in the `excluded` property.
    ///
    /// ## Example
    /// If `excluded` in the configuration is `["Tests", "Docs/Examples"]` and `path` is `"/Users/alex/project"`,
    /// calling `excludedPath(path:)` will produce:
    /// ```
    /// ["/Users/alex/project/Tests", "/Users/alex/project/Docs/Examples"]
    /// ```
    ///
    /// - Note: Paths are combined using string interpolation and a slash separator, without
    ///   normalizing slashes or resolving symbolic links.
    func excludedPath(path: String) -> [String] {
        excluded.map {
            "\(path)/\($0)"
        }
    }
}

/// # Configuration
/// 
/// The `Configuration` struct encapsulates the application's configurable settings,
/// primarily loaded from a YAML file. It centralizes values such as file path exclusions,
/// enabling customizable and reproducible behavior throughout the app.
///
/// - The `excluded` property defines a list of relative paths or file patterns to be excluded from processing.
/// - `Configuration.default` provides a default, empty configuration instance.
/// - Provides initializers for direct configuration or decoding from a `Decoder`.
/// - The `excludedPath(path:)` method produces absolute exclusion paths based on a given root path.
/// - Static `parse(_:)` methods support decoding configuration from a filesystem path or URL using YAML format.
///
/// ## Usage
/// 1. Create a new configuration with specific exclusions or use the default instance.
/// 2. Parse configuration from a YAML file using the static `parse` methods.
/// 3. Use the `excludedPath` method to resolve excluded paths relative to a base path.
///
/// ## Example YAML
/// ```yaml
/// excluded:
///   - Tests
///   - Docs/Examples
/// ```
///
/// ## See Also
/// - [YAMLDecoder](https://github.com/jpsim/Yams) for decoding YAML.
/// - Foundation.URL for file path handling.
///
extension Configuration {
    public static func parse(_ path: String) throws -> Configuration {
        let url = URL(fileURLWithPath: path)
        return try .parse(url)
    }

    /// Parses and returns a `Configuration` instance from the configuration file at the specified filesystem path.
    ///
    /// This method reads a YAML-formatted configuration file from the given `path` and decodes it into a `Configuration`
    /// instance. If the file does not exist, is unreadable, or contains invalid YAML, an error is thrown.
    ///
    /// - Parameter path: A string representing the filesystem path to the YAML configuration file.
    /// - Throws: An error if the file cannot be read or decoded, such as a file-not-found, read error, or YAML decoding failure.
    /// - Returns: A `Configuration` instance populated with values from the provided YAML file.
    ///
    /// ## Example
    /// ```
    /// let config = try Configuration.parse("/Users/alex/project/config.yml")
    /// ```
    ///
    /// - SeeAlso: `parse(_:)` for parsing from a `URL`.
    public static func parse(_ url: URL) throws -> Configuration {
        let decoder = YAMLDecoder()
        let data = try String(contentsOf: url)
        return try decoder.decode(Self.self, from: data)
    }
}
