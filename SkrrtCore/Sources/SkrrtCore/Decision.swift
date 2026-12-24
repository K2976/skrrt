/// The user's choice for one app.
public enum Rule: String, Codable, CaseIterable, Sendable {
    case vpn, normal, block
}

public enum VPNState: Equatable, Sendable {
    case on(tunnelHasIPv6: Bool)
    case off
    case changing
}

/// What the extension does with one new connection.
public enum Decision: Equatable, Sendable {
    case leaveAlone
    case carryOnTunnel
    /// If a VPN's own kill switch forces this into the tunnel, it stays open and the app shows a warning.
    case carryOnPhysical
    case close
}

/// The whole rule table in one place. Every row has a unit test.
public func decide(_ process: SourceProcess, rule: Rule, vpn: VPNState, to destination: Destination) -> Decision {
    guard process.role == .app else { return .leaveAlone }
    switch rule {
    case .block:
        return .close
    case .vpn:
        if destination.isLocal { return .leaveAlone }
        guard case .on(let tunnelHasIPv6) = vpn else { return .close }
        // Without this, IPv6 could leave through Wi-Fi beside an IPv4-only tunnel.
        return destination.isIPv6 && !tunnelHasIPv6 ? .close : .carryOnTunnel
    case .normal:
        // Only for Normal: a VPN app that we did not recognise must still reach its server,
        // but an app on VPN must never get a way around the tunnel.
        if destination.isLocal || destination.isVPNHandshake { return .leaveAlone }
        return vpn == .off ? .leaveAlone : .carryOnPhysical
    }
}
