/// A stable name for an app, used as the key for its rule.
public struct AppIdentity: RawRepresentable, Hashable, Codable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static func apple(_ signingID: String) -> Self { .init(rawValue: "apple:\(signingID)") }
    public static func team(_ teamID: String, _ signingID: String) -> Self { .init(rawValue: "team:\(teamID):\(signingID)") }
    /// Only for apps without a real signature. Anyone can fake a signing ID there, so the path is used.
    public static func unsigned(path: String) -> Self { .init(rawValue: "path:\(path)") }
}

/// What a verified code signature says about a program.
public struct Signature: Sendable {
    public enum Signer: Equatable, Sendable {
        case apple
        case team(String)
        case nobody
    }

    public let signer: Signer
    public let signingID: String
    public init(signer: Signer, signingID: String) {
        self.signer = signer
        self.signingID = signingID
    }

    public func identity(path: String) -> AppIdentity {
        switch signer {
        case .apple: .apple(signingID)
        case .team(let team): .team(team, signingID)
        case .nobody: .unsigned(path: path)
        }
    }
}

/// The process that opened a connection.
public struct SourceProcess: Sendable {
    public enum Role: Equatable, Sendable {
        case app
        /// Never touched: Skrrt itself, VPN software, and Apple background services.
        case skrrt, vpnSoftware, appleService
    }

    public let role: Role
    public let identity: AppIdentity
    /// The app this process belongs to, for helpers such as Chrome's network process.
    public let enclosingApp: AppIdentity?

    /// - Parameters:
    ///   - enclosingSignature: signature of the bundle at `outermostApp(of: path)`, if there is one.
    ///   - canProvideVPN: true if the program is signed with a VPN provider entitlement.
    ///   - ownTeamID: the team that signed Skrrt.
    public init(
        signature: Signature, path: String, enclosingSignature: Signature?,
        canProvideVPN: Bool, ownTeamID: String?
    ) {
        let appPath = Self.outermostApp(of: path)
        identity = signature.identity(path: appPath ?? path)
        enclosingApp = appPath.flatMap { app in enclosingSignature?.identity(path: app) }

        // Exact IDs only. The probes share the first part of Skrrt's ID and must stay normal apps.
        let ownIDs = ["io.github.k2976.Skrrt", "io.github.k2976.Skrrt.Extension"]
        if let ownTeamID, signature.signer == .team(ownTeamID), ownIDs.contains(signature.signingID) {
            role = .skrrt
        } else if canProvideVPN, signature.signer != .nobody {
            role = .vpnSoftware
        } else if signature.signer == .apple,
                  appPath == nil || path.hasPrefix("/System/Library/") || Self.appleServiceApps.contains(signature.signingID) {
            // Finder and many system helpers are .app bundles in /System/Library.
            // Safari's network process lands here too. That is decided after we have
            // logged what macOS really reports for its connections.
            role = .appleService
        } else {
            role = .app
        }
    }

    /// Apps that are the front of an Apple service: calls and iPhone Mirroring.
    private static let appleServiceApps: Set = [
        "com.apple.FaceTime", "com.apple.mobilephone", "com.apple.ScreenContinuity",
    ]

    /// "/Applications/A.app/Contents/Helpers/B.app/Contents/MacOS/B" gives "/Applications/A.app".
    public static func outermostApp(of path: String) -> String? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard let index = parts.firstIndex(where: { $0.lowercased().hasSuffix(".app") && $0.count > 4 }) else { return nil }
        return parts[...index].joined(separator: "/")
    }
}
