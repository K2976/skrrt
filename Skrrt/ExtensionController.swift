import Combine
import NetworkExtension
import SystemExtensions

/// Installs the extension, turns it on and off, and reports what macOS says about it.
@MainActor
final class ExtensionController: NSObject, ObservableObject {
    enum State: Equatable {
        case checking
        case notInstalled
        case waitingForApproval
        case off
        case on
        case failed(String)
    }

    static let extensionID = "io.github.k2976.Skrrt.Extension"

    @Published private(set) var state: State
    private var statusObserver: AnyCancellable?
    private var changeRequest: OSSystemExtensionRequest?

    init(state: State = .checking) {
        self.state = state
        super.init()
        statusObserver = NotificationCenter.default
            .publisher(for: .NEVPNStatusDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
    }

    /// Asks macOS for the real state. The answer arrives in the delegate calls below.
    func refresh() {
        submit(.propertiesRequest(forExtensionWithIdentifier: Self.extensionID, queue: .main))
    }

    func install() {
        state = .checking
        let request = OSSystemExtensionRequest.activationRequest(
            forExtensionWithIdentifier: Self.extensionID, queue: .main)
        changeRequest = request
        submit(request)
    }

    func uninstall() async {
        await turnEverythingOff()
        let request = OSSystemExtensionRequest.deactivationRequest(
            forExtensionWithIdentifier: Self.extensionID, queue: .main)
        changeRequest = request
        submit(request)
    }

    func turnOn() async {
        do {
            let manager = try await savedManager() ?? NETransparentProxyManager()
            let configuration = NETunnelProviderProtocol()
            configuration.providerBundleIdentifier = Self.extensionID
            // macOS requires a value here. No server is used.
            configuration.serverAddress = "This Mac"
            manager.localizedDescription = "Skrrt"
            manager.protocolConfiguration = configuration
            manager.isEnabled = true
            try await manager.saveToPreferences()
            // Starting right after a save fails unless the saved version is loaded again.
            try await manager.loadFromPreferences()
            try manager.connection.startVPNTunnel()
        } catch {
            state = .failed("Skrrt could not be turned on. \(error.localizedDescription)")
        }
    }

    /// The emergency exit. Stops the extension first, then disables it so nothing starts it again.
    func turnEverythingOff() async {
        do {
            guard let manager = try await savedManager() else { return refresh() }
            manager.connection.stopVPNTunnel()
            manager.isEnabled = false
            try await manager.saveToPreferences()
            refresh()
        } catch {
            state = .failed("""
                Skrrt could not turn itself off. Turn it off in System Settings instead. \
                \(error.localizedDescription)
                """)
        }
    }

    private func submit(_ request: OSSystemExtensionRequest) {
        request.delegate = self
        OSSystemExtensionManager.shared.submitRequest(request)
    }

    private func savedManager() async throws -> NETransparentProxyManager? {
        try await NETransparentProxyManager.loadAllFromPreferences().first
    }

    private func readProxyStatus() async {
        do {
            let status = try await savedManager()?.connection.status
            state = status == .connected ? .on : .off
        } catch {
            state = .failed("Skrrt could not read its status. \(error.localizedDescription)")
        }
    }

    private static func explain(_ error: Error) -> String {
        guard let code = (error as? OSSystemExtensionError)?.code else { return error.localizedDescription }
        switch code {
        case .unsupportedParentBundleLocation:
            return "Move Skrrt to the Applications folder and open it from there."
        case .missingEntitlement, .codeSignatureInvalid, .validationFailed:
            return "This copy of Skrrt is not signed correctly, so macOS will not load its extension. (Code \(code.rawValue))"
        case .extensionNotFound:
            return "The extension is missing from this copy of Skrrt."
        case .forbiddenBySystemPolicy:
            return "This Mac is managed, and its rules do not allow the extension."
        case .requestCanceled, .authorizationRequired:
            return "macOS did not get your approval. Try again when you are ready."
        default:
            return "\(error.localizedDescription) (Code \(code.rawValue))"
        }
    }
}

extension ExtensionController: OSSystemExtensionRequestDelegate {
    func request(
        _ request: OSSystemExtensionRequest,
        actionForReplacingExtension existing: OSSystemExtensionProperties,
        withExtension ext: OSSystemExtensionProperties
    ) -> OSSystemExtensionRequest.ReplacementAction {
        .replace
    }

    func requestNeedsUserApproval(_ request: OSSystemExtensionRequest) {
        state = .waitingForApproval
    }

    func request(
        _ request: OSSystemExtensionRequest,
        didFinishWithResult result: OSSystemExtensionRequest.Result
    ) {
        // Status questions can end up here too. Refreshing for those would never stop.
        guard request === changeRequest else { return }
        changeRequest = nil
        if result == .willCompleteAfterReboot {
            state = .failed("Restart your Mac to finish changing the extension.")
        } else {
            refresh()
        }
    }

    func request(_ request: OSSystemExtensionRequest, didFailWithError error: Error) {
        state = .failed(Self.explain(error))
    }

    func request(_ request: OSSystemExtensionRequest, foundProperties properties: [OSSystemExtensionProperties]) {
        let installed = properties.filter { !$0.isUninstalling }
        if installed.contains(where: \.isEnabled) {
            Task { await readProxyStatus() }
        } else if installed.contains(where: \.isAwaitingUserApproval) {
            state = .waitingForApproval
        } else {
            state = .notInstalled
        }
    }
}
