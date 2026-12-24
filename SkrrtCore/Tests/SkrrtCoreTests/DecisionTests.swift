import Testing
@testable import SkrrtCore

private let web = Destination(host: "1.1.1.1", port: 443, isUDP: false)
private let webIPv6 = Destination(host: "2606:4700:4700::1111", port: 443, isUDP: false)
private let printer = Destination(host: "192.168.1.20", port: 631, isUDP: false)
private let handshake = Destination(host: "1.1.1.1", port: 4500, isUDP: true)
private let vpnOn = VPNState.on(tunnelHasIPv6: true)

private func process(
    _ signer: Signature.Signer = .team("TEAM"), _ id: String = "com.example.app",
    path: String = "/Applications/Example.app/Contents/MacOS/Example", canProvideVPN: Bool = false
) -> SourceProcess {
    SourceProcess(
        signature: Signature(signer: signer, signingID: id), path: path,
        enclosingSignature: nil, canProvideVPN: canProvideVPN, ownTeamID: "OURS"
    )
}

@Test("Every row of the rule table", arguments: [
    (Rule.vpn, vpnOn, Decision.carryOnTunnel),
    (.vpn, .off, .close),
    (.vpn, .changing, .close),
    (.normal, vpnOn, .carryOnPhysical),
    (.normal, .off, .leaveAlone),
    (.normal, .changing, .carryOnPhysical),
    (.block, vpnOn, .close),
    (.block, .off, .close),
    (.block, .changing, .close),
])
func ruleTable(rule: Rule, vpn: VPNState, expected: Decision) {
    #expect(decide(process(), rule: rule, vpn: vpn, to: web) == expected)
}

@Test("Never-touch programs are left alone with every rule and VPN state", arguments: [
    process(.team("OURS"), "io.github.k2976.Skrrt"),
    process(.team("OURS"), "io.github.k2976.Skrrt.Extension"),
    process(canProvideVPN: true),
    process(.apple, "com.apple.apsd", path: "/System/Library/PrivateFrameworks/ApplePushService.framework/apsd"),
    process(.apple, "com.apple.finder", path: "/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder"),
    process(.apple, "com.apple.FaceTime", path: "/System/Applications/FaceTime.app/Contents/MacOS/FaceTime"),
    process(.apple, "com.apple.ScreenContinuity", path: "/System/Applications/iPhone Mirroring.app/Contents/MacOS/iPhone Mirroring"),
])
func neverTouch(program: SourceProcess) {
    for rule in Rule.allCases {
        for vpn in [vpnOn, .off, .changing] {
            #expect(decide(program, rule: rule, vpn: vpn, to: web) == .leaveAlone)
        }
    }
}

@Test func programsThatOnlyLookSpecialAreNormalApps() {
    // Same start of the ID as Skrrt.
    #expect(process(.team("OURS"), "io.github.k2976.Skrrt.ProbeA").role == .app)
    // Skrrt's ID, but signed by someone else or by nobody.
    #expect(process(.team("OTHER"), "io.github.k2976.Skrrt").role == .app)
    #expect(process(.nobody, "io.github.k2976.Skrrt").role == .app)
    // Claims to be a VPN without a real signature.
    #expect(process(.nobody, canProvideVPN: true).role == .app)
    // Not from Apple, even if the path looks like it.
    #expect(process(.team("OTHER"), path: "/System/Library/Fake.app/Contents/MacOS/Fake").role == .app)
    // Apple apps can have rules.
    #expect(process(.apple, "com.apple.mail", path: "/System/Applications/Mail.app/Contents/MacOS/Mail").role == .app)
}

@Test func ipv6IsClosedWhenTheTunnelHasNone() {
    #expect(decide(process(), rule: .vpn, vpn: .on(tunnelHasIPv6: false), to: webIPv6) == .close)
    #expect(decide(process(), rule: .vpn, vpn: .on(tunnelHasIPv6: false), to: web) == .carryOnTunnel)
    #expect(decide(process(), rule: .vpn, vpn: vpnOn, to: webIPv6) == .carryOnTunnel)
}

@Test func localNetworkIsLeftAloneExceptForBlock() {
    #expect(decide(process(), rule: .vpn, vpn: .off, to: printer) == .leaveAlone)
    #expect(decide(process(), rule: .normal, vpn: vpnOn, to: printer) == .leaveAlone)
    #expect(decide(process(), rule: .block, vpn: .off, to: printer) == .close)
}

@Test func vpnHandshakePortsNeverHelpAnAppLeaveTheTunnel() {
    #expect(decide(process(), rule: .normal, vpn: .changing, to: handshake) == .leaveAlone)
    #expect(decide(process(), rule: .vpn, vpn: .off, to: handshake) == .close)
    #expect(decide(process(), rule: .vpn, vpn: vpnOn, to: handshake) == .carryOnTunnel)
    #expect(decide(process(), rule: .block, vpn: .off, to: handshake) == .close)
    #expect(!Destination(host: "1.1.1.1", port: 4500, isUDP: false).isVPNHandshake)
}

@Test("Local addresses", arguments: [
    "127.0.0.1", "10.1.2.3", "172.16.0.1", "172.31.255.1", "192.168.0.1", "169.254.1.1", "224.0.0.251",
    "255.255.255.255", "::1", "fe80::1", "fe80::1%en0", "fd00::1", "ff02::fb", "::ffff:192.168.0.1",
    "localhost", "Printer.local", "printer.local.",
])
func localAddresses(host: String) {
    #expect(Destination(host: host, port: 80, isUDP: false).isLocal)
}

@Test("Internet addresses", arguments: [
    "1.1.1.1", "172.15.0.1", "172.32.0.1", "192.169.0.1", "169.253.0.1", "2606:4700:4700::1111",
    "::ffff:1.1.1.1", "example.com", "notlocal", "local.example.com",
])
func internetAddresses(host: String) {
    #expect(!Destination(host: host, port: 80, isUDP: false).isLocal)
}

@Test func ipv4WrittenAsIPv6CountsAsIPv4() {
    #expect(!Destination(host: "::ffff:1.1.1.1", port: 443, isUDP: false).isIPv6)
    #expect(webIPv6.isIPv6)
}
