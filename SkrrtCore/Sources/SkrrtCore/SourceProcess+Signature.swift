import Foundation
import Security

/// Reads code signatures. The app and the extension both use this, so an app always gets the same identity.
extension SourceProcess {
    /// The running process behind an audit token.
    public init?(auditToken: Data) {
        self.init(guest: [kSecGuestAttributeAudit: auditToken])
    }

    /// An app on disk, such as "/Applications/Example.app".
    public init?(appAt path: String) {
        guard let code = Self.staticCode(at: path), let info = Self.signingInfo(code) else { return nil }
        let executable = (info[kSecCodeInfoMainExecutable as String] as? URL)?.path ?? path
        let signature = Self.signature(ofBundle: code, info: info)
        self.init(signature: signature, path: executable, enclosingSignature: signature,
                  canProvideVPN: Self.canProvideVPN(info), ownTeamID: Self.ownTeamID)
    }

    // Reads the signature for every connection. Cache this before rules apply to all apps.
    init?(guest attributes: [CFString: Any]) {
        var code: SecCode?
        guard SecCodeCopyGuestWithAttributes(nil, attributes as CFDictionary, [], &code) == errSecSuccess, let code,
              let staticCode = Self.staticCode(of: code), let info = Self.signingInfo(staticCode),
              let path = (info[kSecCodeInfoMainExecutable as String] as? URL)?.path
        else { return nil }
        let enclosing = Self.outermostApp(of: path).flatMap { app -> Signature? in
            guard let bundle = Self.staticCode(at: app), let bundleInfo = Self.signingInfo(bundle) else { return nil }
            return Self.signature(ofBundle: bundle, info: bundleInfo)
        }
        self.init(
            signature: Self.signature(from: info) { SecCodeCheckValidity(code, [], $0) == errSecSuccess },
            path: path, enclosingSignature: enclosing,
            canProvideVPN: Self.canProvideVPN(info), ownTeamID: Self.ownTeamID
        )
    }

    private static let ownTeamID: String? = {
        var code: SecCode?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return nil }
        return staticCode(of: code).flatMap(signingInfo)?[kSecCodeInfoTeamIdentifier as String] as? String
    }()

    private static func canProvideVPN(_ info: [String: Any]) -> Bool {
        let entitlements = info[kSecCodeInfoEntitlementsDict as String] as? [String: Any]
        let providers = entitlements?["com.apple.developer.networking.networkextension"] as? [String] ?? []
        return providers.contains { $0.hasPrefix("packet-tunnel-provider") }
    }

    private static func signature(ofBundle code: SecStaticCode, info: [String: Any]) -> Signature {
        // Checking every file in a large app takes seconds. macOS checks the code itself when it runs.
        let quick = SecCSFlags(rawValue: kSecCSBasicValidateOnly)
        return signature(from: info) { SecStaticCodeCheckValidity(code, quick, $0) == errSecSuccess }
    }

    /// Trusts the names in a signature only if the certificate really comes from Apple.
    private static func signature(from info: [String: Any], satisfies: (SecRequirement) -> Bool) -> Signature {
        let signer: Signature.Signer
        if let apple = requirement("anchor apple"), satisfies(apple) {
            signer = .apple
        } else if let team = info[kSecCodeInfoTeamIdentifier as String] as? String,
                  let issued = requirement("anchor apple generic"), satisfies(issued) {
            signer = .team(team)
        } else {
            signer = .nobody
        }
        return Signature(signer: signer, signingID: info[kSecCodeInfoIdentifier as String] as? String ?? "")
    }

    private static func requirement(_ text: String) -> SecRequirement? {
        var requirement: SecRequirement?
        return SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess ? requirement : nil
    }

    private static func staticCode(at path: String) -> SecStaticCode? {
        var code: SecStaticCode?
        return SecStaticCodeCreateWithPath(URL(fileURLWithPath: path) as CFURL, [], &code) == errSecSuccess ? code : nil
    }

    private static func staticCode(of code: SecCode) -> SecStaticCode? {
        var staticCode: SecStaticCode?
        return SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess ? staticCode : nil
    }

    private static func signingInfo(_ code: SecStaticCode) -> [String: Any]? {
        var info: CFDictionary?
        let flags = SecCSFlags(rawValue: kSecCSSigningInformation)
        return SecCodeCopySigningInformation(code, flags, &info) == errSecSuccess ? info as? [String: Any] : nil
    }
}
