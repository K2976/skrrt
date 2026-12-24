import NetworkExtension
import SkrrtCore
import os

/// Stage 1: sees every new connection and leaves all of them alone.
final class TransparentProxyProvider: NETransparentProxyProvider {
    private let log = Logger(subsystem: "io.github.k2976.Skrrt.Extension", category: "proxy")

    override func startProxy(options: [String: Any]? = nil, completionHandler: @escaping (Error?) -> Void) {
        let settings = NETransparentProxyNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        // Both networks are nil on purpose. A wildcard address with port 0 is not allowed here.
        settings.includedNetworkRules = [
            NENetworkRule(
                remoteNetwork: nil, remotePrefix: 0,
                localNetwork: nil, localPrefix: 0,
                protocol: .any, direction: .outbound
            )
        ]
        setTunnelNetworkSettings(settings) { [log] error in
            if let error {
                log.error("Could not start: \(error.localizedDescription, privacy: .public)")
            } else {
                log.notice("Started")
            }
            completionHandler(error)
        }
    }

    override func stopProxy(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        log.notice("Stopped, reason \(reason.rawValue)")
        completionHandler()
    }

    // The UDP calls are not overridden. Their default passes the flow to this method,
    // where returning false means "leave alone" for TCP and UDP.
    override func handleNewFlow(_ flow: NEAppProxyFlow) -> Bool {
        #if DEBUG
        let process = SourceApp.process(for: flow.metaData)
        log.debug("""
            \(flow is NEAppProxyUDPFlow ? "UDP" : "TCP", privacy: .public) \
            reported=\(flow.metaData.sourceAppSigningIdentifier, privacy: .public) \
            process=\(process?.identity.rawValue ?? "unknown", privacy: .public) \
            app=\(process?.enclosingApp?.rawValue ?? "none", privacy: .public) \
            role=\(process.map { "\($0.role)" } ?? "unknown", privacy: .public)
            """)
        #endif
        return false
    }
}
