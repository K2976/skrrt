import ServiceManagement
import SwiftUI

/// The big painted card: is Skrrt on, is the VPN on, and which addresses are visible.
struct StatusCard: View {
    @EnvironmentObject private var controller: ExtensionController
    @EnvironmentObject private var network: NetworkStatus
    let hasRules: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Label(controller.state.title, systemImage: controller.state.symbol)
                    .font(.loud(.title))
                    .accessibilityAddTraits(.isHeader)
                Text(controller.state.explanation)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 460, alignment: .leading)
                if hasRules, ![.on, .checking].contains(controller.state) {
                    Label("Your rules do nothing right now. Apps on VPN can use your normal connection, and apps on Block can connect.",
                          systemImage: "exclamationmark.triangle.fill")
                        .fontWeight(.semibold)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 460, alignment: .leading)
                        .padding(.top, 6)
                }
            }
            HStack(spacing: 10) {
                mainAction
                if ![.notInstalled, .off].contains(controller.state) {
                    Button("Turn everything off") { Task { await controller.turnEverythingOff() } }
                        .buttonStyle(PillButtonStyle(look: controller.state == .on ? .rubber : .outline))
                        .help("Stops Skrrt at once. All apps go back to the usual macOS route.")
                }
            }
            .buttonStyle(PillButtonStyle())
            Divider().overlay(.black.opacity(0.4))
            addresses
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.black)
        .background(TireMarkBackground())
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        // The card looks the same in light and dark mode, because black on paint is always readable.
        .environment(\.colorScheme, .light)
    }

    @ViewBuilder private var mainAction: some View {
        switch controller.state {
        case .notInstalled:
            Button("Install extension") { controller.install() }
        case .waitingForApproval:
            Button("Open System Settings") { SMAppService.openSystemSettingsLoginItems() }
        case .off:
            Button("Turn on") { Task { await controller.turnOn() } }
        case .failed:
            Button("Try again") { controller.install() }
        case .checking, .on:
            EmptyView()
        }
    }

    private var addresses: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 28) {
                fact("VPN", network.vpnIsOn ? "On" : "Off")
                fact("Normal IP", network.normalAddress.words)
                fact("VPN IP", network.vpnIsOn ? network.vpnAddress.words : "VPN is off")
                Spacer(minLength: 0)
                Button { network.refreshAddresses() } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.black)
                .keyboardShortcut("r")
            }
            Text("Skrrt asks \(AddressCheck.service) for these addresses when this window opens, when the VPN changes, or when you press Refresh.")
                .font(.caption)
        }
    }

    private func fact(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).font(.caption.weight(.semibold))
            Text(value).font(.title3.weight(.bold)).monospacedDigit().textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
    }
}

extension NetworkStatus.Address {
    var words: String {
        switch self {
        case .unknown: "Not checked"
        case .checking: "Checking"
        case .unavailable: "No connection"
        case .forcedThroughVPN: "Forced through VPN"
        case .found(let ip): ip
        }
    }
}

extension ExtensionController.State {
    var title: String {
        switch self {
        case .checking: "Checking"
        case .notInstalled: "Extension not installed"
        case .waitingForApproval: "Waiting for your approval"
        case .off: "Skrrt is off"
        case .on: "Skrrt is on"
        case .failed: "Something went wrong"
        }
    }

    var symbol: String {
        switch self {
        case .checking: "hourglass"
        case .notInstalled: "square.and.arrow.down"
        case .waitingForApproval: "hand.raised"
        case .off: "pause.circle"
        case .on: "checkmark.circle"
        case .failed: "exclamationmark.triangle"
        }
    }

    var explanation: String {
        switch self {
        case .checking:
            "Asking macOS about the extension."
        case .notInstalled:
            "Skrrt needs a system extension to see new connections. macOS will say that Skrrt wants to add one. Nothing changes until you approve it in System Settings."
        case .waitingForApproval:
            Self.approvalSteps + " Then come back here."
        case .off:
            "All apps use the usual macOS route. The first time you turn Skrrt on, macOS asks if it may add a proxy configuration. Choose Allow."
        case .on:
            "Skrrt sees new connections and leaves all of them alone."
        case .failed(let reason):
            reason
        }
    }

    private static var approvalSteps: String {
        if #available(macOS 15, *) {
            "In System Settings, open General > Login Items & Extensions > Network Extensions and turn on Skrrt."
        } else {
            "In System Settings, open Privacy & Security, scroll down to Security and choose Allow."
        }
    }
}
