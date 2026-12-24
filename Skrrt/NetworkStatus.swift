import Combine
import Network

/// Is a VPN on, and which IP addresses does the internet see?
final class NetworkStatus: ObservableObject {
    enum Address: Equatable {
        case unknown, checking, unavailable
        /// The check was tied to Wi-Fi or Ethernet, but macOS sent it through the VPN.
        case forcedThroughVPN
        case found(String)
    }

    @Published private(set) var vpnIsOn: Bool
    @Published private(set) var normalAddress: Address
    @Published private(set) var vpnAddress: Address

    private let monitor = NWPathMonitor()
    private var check: Task<Void, Never>?

    enum KillSwitchEffect: Equatable {
        case normalAppsUseVPN, normalAppsHaveNoInternet
    }

    /// What the VPN app's own kill switch does to Normal apps, if it seems to be on.
    var killSwitch: KillSwitchEffect? {
        guard vpnIsOn else { return nil }
        if normalAddress == .forcedThroughVPN { return .normalAppsUseVPN }
        if case .found = vpnAddress, normalAddress == .unavailable { return .normalAppsHaveNoInternet }
        return nil
    }

    init(vpnIsOn: Bool = false, normalAddress: Address = .unknown, vpnAddress: Address = .unknown) {
        self.vpnIsOn = vpnIsOn
        self.normalAddress = normalAddress
        self.vpnAddress = vpnAddress
    }

    /// Call this each time the window opens.
    func windowOpened() {
        refreshAddresses()
        guard monitor.pathUpdateHandler == nil else { return }
        monitor.pathUpdateHandler = { [weak self] _ in
            Task { @MainActor in self?.networkChanged() }
        }
        monitor.start(queue: .main)
    }

    /// Runs only when the window opens, when the VPN changes, or when the user asks.
    func refreshAddresses() {
        check?.cancel()
        check = Task {
            let routes = RouteFinder.mainRoutes()
            vpnIsOn = routes.tunnel != nil
            normalAddress = .checking
            vpnAddress = vpnIsOn ? .checking : .unavailable
            let physical = await AddressCheck.physicalInterface()
            let tunnel = await AddressCheck.interfaces().first { $0.name == routes.tunnel }
            // Without an interface there is nothing to tie the check to, so there is no honest answer.
            async let normal = physical == nil ? nil : AddressCheck.run(through: physical)
            async let vpn = tunnel == nil ? nil : AddressCheck.run(through: tunnel)
            let answers = await (normal, vpn)
            guard !Task.isCancelled else { return }
            normalAddress = answers.0.map { $0.usedTunnel ? .forcedThroughVPN : .found($0.ip) } ?? .unavailable
            vpnAddress = answers.1.map { .found($0.ip) } ?? .unavailable
        }
    }

    private func networkChanged() {
        if (RouteFinder.mainRoutes().tunnel != nil) != vpnIsOn { refreshAddresses() }
    }
}
