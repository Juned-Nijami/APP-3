/// Text that ships with the exercise content in several languages, keyed by language code ("en", "ar").
public struct LocalizedText<Value: Codable & Sendable & Equatable>: Codable, Sendable, Equatable {
    public let values: [String: Value]

    public init(_ values: [String: Value]) {
        self.values = values
    }

    public init(from decoder: Decoder) throws {
        values = try decoder.singleValueContainer().decode([String: Value].self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(values)
    }

    /// The value for `languageCode`, falling back to its base language ("ar-SA" → "ar") and then English.
    public func resolve(_ languageCode: String) -> Value? {
        if let exact = values[languageCode] { return exact }
        let base = languageCode.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init)
        if let base, let match = values[base] { return match }
        return values[LocalizedTextDefaults.fallbackLanguage]
    }

    public var languages: Set<String> { Set(values.keys) }
}

public enum LocalizedTextDefaults {
    public static let fallbackLanguage = "en"
}
