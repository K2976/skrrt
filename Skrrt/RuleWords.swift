import SkrrtCore

/// The plain words for each choice, the same everywhere in the app.
extension Rule {
    var name: String {
        switch self {
        case .vpn: "VPN"
        case .normal: "Normal"
        case .block: "Block"
        }
    }

    var symbol: String {
        switch self {
        case .vpn: "lock.shield"
        case .normal: "wifi"
        case .block: "nosign"
        }
    }

    var meaning: String {
        switch self {
        case .vpn: "Uses only the VPN. If the VPN is off, the app gets no internet."
        case .normal: "Uses normal Wi-Fi or Ethernet, never the VPN. Every app starts here."
        case .block: "No connections at all."
        }
    }
}

enum KnownLimits {
    static let all = [
        "Skrrt is not a VPN. You need a VPN app too.",
        "Site name lookups go through one shared macOS service. Normal apps may use the VPN's lookup service, and a VPN app without internet may still reveal the names of sites it tries to reach.",
        "If your VPN app's own kill switch is on, Normal apps will use the VPN too, or lose internet.",
        "Skrrt works with one VPN at a time.",
        "VPN apps, FaceTime, iPhone Mirroring and Apple background services are always left alone.",
    ]
}
