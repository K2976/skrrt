import Foundation
import Testing
@testable import SkrrtCore

/// These read real signatures of apps that every Mac has.
@Test("Apple apps on this Mac", arguments: [
    ("/System/Applications/Mail.app", "apple:com.apple.mail", SourceProcess.Role.app),
    ("/System/Applications/FaceTime.app", "apple:com.apple.FaceTime", .appleService),
    ("/System/Library/CoreServices/Finder.app", "apple:com.apple.finder", .appleService),
])
func appleApps(path: String, identity: String, role: SourceProcess.Role) throws {
    let app = try #require(SourceProcess(appAt: path))
    #expect(app.identity.rawValue == identity)
    #expect(app.enclosingApp == app.identity)
    #expect(app.role == role)
}

@Test func aMissingAppHasNoIdentity() {
    #expect(SourceProcess(appAt: "/Applications/Does Not Exist.app") == nil)
}

@Test func theRunningTestProcessCanBeRead() {
    #expect(SourceProcess(guest: [kSecGuestAttributePid: getpid()]) != nil)
}
