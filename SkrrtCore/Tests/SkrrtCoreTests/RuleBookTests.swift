import Foundation
import Testing
@testable import SkrrtCore

private let chrome = AppIdentity.team("GOOGLE", "com.google.Chrome")

private func helper(team: String = "GOOGLE") -> SourceProcess {
    SourceProcess(
        signature: Signature(signer: .team(team), signingID: "com.google.Chrome.helper"),
        path: "/Applications/Google Chrome.app/Contents/Frameworks/Helpers/Google Chrome Helper.app/Contents/MacOS/Helper",
        enclosingSignature: Signature(signer: .team("GOOGLE"), signingID: "com.google.Chrome"),
        canProvideVPN: false, ownTeamID: nil
    )
}

@Test func appsWithoutARuleAreNormal() {
    #expect(RuleBook().rule(for: helper()) == .normal)
}

@Test func helpersFollowTheAppAroundThem() {
    var book = RuleBook()
    book[chrome] = .vpn
    #expect(book.rule(for: helper()) == .vpn)
    // A helper from another company inside the same app must not escape the rule.
    #expect(book.rule(for: helper(team: "OTHER")) == .vpn)
}

@Test func aProcessWithItsOwnRuleUsesIt() {
    var book = RuleBook()
    book[chrome] = .vpn
    book[.team("GOOGLE", "com.google.Chrome.helper")] = .block
    #expect(book.rule(for: helper()) == .block)
}

@Test func unsignedAppsAreMatchedByPath() {
    func unsigned(_ path: String) -> SourceProcess {
        let signature = Signature(signer: .nobody, signingID: "com.google.Chrome")
        return SourceProcess(
            signature: signature, path: path, enclosingSignature: signature, canProvideVPN: false, ownTeamID: nil)
    }
    var book = RuleBook()
    book[chrome] = .vpn
    book[.unsigned(path: "/Applications/Old.app")] = .block
    #expect(book.rule(for: unsigned("/Applications/Old.app/Contents/MacOS/Old")) == .block)
    #expect(book.rule(for: unsigned("/Applications/Fake.app/Contents/MacOS/Fake")) == .normal)
}

@Test func outermostApp() {
    #expect(SourceProcess.outermostApp(of: "/Applications/A.app/Contents/B.app/Contents/MacOS/B") == "/Applications/A.app")
    #expect(SourceProcess.outermostApp(of: "/usr/bin/curl") == nil)
    #expect(SourceProcess.outermostApp(of: "") == nil)
}

@Test func normalIsNotStored() {
    var book = RuleBook()
    book[chrome] = .block
    book[chrome] = .normal
    #expect(book.rules.isEmpty)
}

struct RuleStoreTests {
    private let store = RuleStore(
        file: FileManager.default.temporaryDirectory.appendingPathComponent("SkrrtTests-\(UUID().uuidString)/rules.json"))
    private var book: RuleBook {
        var book = RuleBook()
        book[chrome] = .vpn
        return book
    }

    private func breakFile(_ url: URL, with text: String = "{ not json") throws {
        try Data(text.utf8).write(to: url)
    }

    @Test func firstRunHasNoRulesAndNoWarning() {
        let result = store.load()
        #expect(result.rules == RuleBook() && result.warning == nil)
    }

    @Test func rulesSurviveSavingAndLoading() throws {
        try store.save(book)
        let result = store.load()
        #expect(result.rules == book && result.warning == nil)
    }

    @Test("Broken files", arguments: [
        "", "{ not json", "[]", #"{"version":1,"rules":{"a":"maybe"}}"#, #"{"version":99,"rules":{}}"#,
    ])
    func aBrokenFileUsesTheLastGoodCopy(text: String) throws {
        try store.save(book)
        try breakFile(store.file, with: text)
        let result = store.load()
        #expect(result.rules == book && result.warning == .usedLastGoodCopy)
    }

    @Test func twoBrokenFilesGiveAClearWarning() throws {
        try store.save(book)
        try breakFile(store.file)
        try breakFile(store.lastGoodCopy)
        let result = store.load()
        #expect(result.rules == RuleBook() && result.warning == .rulesLost)
    }
}
