import Foundation
import NetworkExtension
import Security
import SkrrtCore

/// Works out which app opened a connection, from the code signature of the running process.
enum SourceApp {
    static func process(for metaData: NEFlowMetaData) -> SourceProcess? {
        guard let token = metaData.sourceAppAuditToken else { return nil }
        return process(matching: [kSecGuestAttributeAudit: token])
    }

    // Reads the signature for every connection. Cache this before rules apply to all apps.
    static func process(matching attributes: [CFString: Any]) -> SourceProcess? {
        var code: SecCode?
        guard SecCodeCopyGuestWithAttributes(nil, attributes as CFDictionary, [], &code) == errSecSuccess, let code,
              let staticCode = staticCode(of: code), let info = signingInfo(staticCode),
              let path = (info[kSecCodeInfoMainExecutable as String] as? URL)?.path
        else { return nil }

        let signature = signature(from: info) { SecCodeCheckValidity(code, [], $0) == errSecSuccess }
        let entitlements = info[kSecCodeInfoEntitlementsDict as String] as? [String: Any]
        let providers = entitlements?["com.apple.developer.networking.networkextension"] as? [String] ?? []
        return SourceProcess(
            signature: signature,
            path: path,
            enclosingSignature: SourceProcess.outermostApp(of: path).flatMap(bundleSignature),
            canProvideVPN: providers.contains { $0.hasPrefix("packet-tunnel-provider") },
            ownTeamID: ownTeamID
        )
    }

    private static let ownTeamID: String? = {
        var code: SecCode?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return nil }
        return staticCode(of: code).flatMap(signingInfo)?[kSecCodeInfoTeamIdentifier as String] as? String
    }()

    private static func bundleSignature(at path: String) -> Signature? {
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(URL(fileURLWithPath: path) as CFURL, [], &code) == errSecSuccess,
              let code, let info = signingInfo(code) else { return nil }
        // Checking every file in a large app takes seconds. macOS already checked the running code.
        let quick = SecCSFlags(rawValue: kSecCSBasicValidateOnly)
        return signature(from: info) { SecStaticCodeCheckValidity(code, quick, $0) == errSecSuccess }
    }

    /// Trusts the names in a signature only if the certificate really comes from Apple.
    private static func signature(from info: [String: Any], satisfies: (SecRequirement) -> Bool) -> Signature {
        let signingID = info[kSecCodeInfoIdentifier as String] as? String ?? ""
        let signer: Signature.Signer
        if let apple = requirement("anchor apple"), satisfies(apple) {
            signer = .apple
        } else if let team = info[kSecCodeInfoTeamIdentifier as String] as? String,
                  let issued = requirement("anchor apple generic"), satisfies(issued) {
            signer = .team(team)
        } else {
            signer = .nobody
        }
        return Signature(signer: signer, signingID: signingID)
    }

    private static func requirement(_ text: String) -> SecRequirement? {
        var requirement: SecRequirement?
        return SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess ? requirement : nil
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
