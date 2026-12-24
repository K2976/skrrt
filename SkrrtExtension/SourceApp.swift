import Foundation
import NetworkExtension
import Security

/// The process that opened a connection, as macOS and its code signature describe it.
struct SourceApp {
    /// What the flow itself says. Can be empty for system processes.
    let reportedID: String
    /// Read from the code signature of the running process.
    let signingID: String?
    let teamID: String?
    let path: String?

    init(_ metaData: NEFlowMetaData) {
        reportedID = metaData.sourceAppSigningIdentifier
        let info = metaData.sourceAppAuditToken.flatMap(Self.signingInfo) ?? [:]
        signingID = info[kSecCodeInfoIdentifier as String] as? String
        teamID = info[kSecCodeInfoTeamIdentifier as String] as? String
        path = (info[kSecCodeInfoMainExecutable as String] as? URL)?.path
    }

    private static func signingInfo(auditToken: Data) -> [String: Any]? {
        let attributes = [kSecGuestAttributeAudit: auditToken] as CFDictionary
        var code: SecCode?
        guard SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess, let code else { return nil }
        var staticCode: SecStaticCode?
        guard SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else { return nil }
        var info: CFDictionary?
        let flags = SecCSFlags(rawValue: kSecCSSigningInformation)
        guard SecCodeCopySigningInformation(staticCode, flags, &info) == errSecSuccess else { return nil }
        return info as? [String: Any]
    }
}
