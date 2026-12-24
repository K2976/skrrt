import Foundation

/// All rules the user has set. Apps without a rule are Normal.
public struct RuleBook: Equatable, Sendable {
    public private(set) var rules: [AppIdentity: Rule] = [:]

    public init() {}

    public subscript(app: AppIdentity) -> Rule {
        get { rules[app] ?? .normal }
        // Normal is the default, so it is not stored.
        set { rules[app] = newValue == .normal ? nil : newValue }
    }

    /// A process uses its own rule if it has one, otherwise the rule of the app around it.
    public func rule(for process: SourceProcess) -> Rule {
        rules[process.identity] ?? process.enclosingApp.map { self[$0] } ?? .normal
    }
}

extension RuleBook: Codable {
    private enum CodingKeys: String, CodingKey { case version, rules }
    private static let version = 1

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let version = try values.decode(Int.self, forKey: .version)
        guard version == Self.version else {
            throw DecodingError.dataCorruptedError(forKey: .version, in: values, debugDescription: "Unknown version \(version)")
        }
        let stored = try values.decode([String: Rule].self, forKey: .rules)
        rules = Dictionary(uniqueKeysWithValues: stored.map { (AppIdentity(rawValue: $0.key), $0.value) })
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(Self.version, forKey: .version)
        try values.encode(Dictionary(uniqueKeysWithValues: rules.map { ($0.key.rawValue, $0.value) }), forKey: .rules)
    }
}

/// Keeps rules in a file, with a second copy in case the first one breaks.
public struct RuleStore: Sendable {
    public enum Warning: Equatable, Sendable {
        /// The file was missing or broken. The last good copy is in use.
        case usedLastGoodCopy
        /// Both copies are broken. No rules are in use, so VPN apps are not protected.
        case rulesLost
    }

    public let file: URL
    public var lastGoodCopy: URL { file.appendingPathExtension("last-good") }

    public init(file: URL) { self.file = file }

    public func load() -> (rules: RuleBook, warning: Warning?) {
        if let rules = read(file) { return (rules, nil) }
        if let rules = read(lastGoodCopy) { return (rules, .usedLastGoodCopy) }
        let isFirstRun = [file, lastGoodCopy].allSatisfy { !FileManager.default.fileExists(atPath: $0.path) }
        return (RuleBook(), isFirstRun ? nil : .rulesLost)
    }

    public func save(_ rules: RuleBook) throws {
        let data = try JSONEncoder().encode(rules)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        // One after the other, so a crash can never break both.
        try data.write(to: file, options: .atomic)
        try data.write(to: lastGoodCopy, options: .atomic)
    }

    private func read(_ url: URL) -> RuleBook? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(RuleBook.self, from: $0) }
    }
}
