import Foundation
import Network

/// Asks a public service which IP address it sees, over a connection tied to one interface.
nonisolated enum AddressCheck {
    static let service = "Cloudflare (1.1.1.1)"

    struct Answer: Equatable, Sendable {
        let ip: String
        let country: String
        /// True if the connection really ran through a tunnel, whatever interface was asked for.
        /// A VPN's own kill switch makes macOS do that.
        let usedTunnel: Bool
    }

    static func run(host: String = "1.1.1.1", through interface: NWInterface?) async -> Answer? {
        let queue = DispatchQueue(label: "address-check")
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, "one.one.one.one")
        let parameters = NWParameters(tls: tls)
        parameters.requiredInterface = interface
        let connection = NWConnection(host: NWEndpoint.Host(host), port: 443, using: parameters)
        defer { connection.cancel() }

        nonisolated(unsafe) var usedTunnel = false
        let reply: Data? = await withCheckedContinuation { continuation in
            // Everything here runs on one queue, so the first result wins.
            nonisolated(unsafe) var waiting: CheckedContinuation<Data?, Never>? = continuation
            @Sendable func finish(_ data: Data?) { waiting?.resume(returning: data); waiting = nil }
            @Sendable func read(_ soFar: Data) {
                connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, done, error in
                    let all = soFar + (data ?? Data())
                    if done || error != nil || all.count > 65_536 { finish(all) } else { read(all) }
                }
            }
            connection.stateUpdateHandler = { state in
                if case .ready = state { usedTunnel = connection.currentPath?.usesInterfaceType(.other) ?? false }
                if case .failed = state { finish(nil) }
            }
            connection.start(queue: queue)
            let request = "GET /cdn-cgi/trace HTTP/1.1\r\nHost: one.one.one.one\r\nConnection: close\r\n\r\n"
            connection.send(content: Data(request.utf8), completion: .contentProcessed { if $0 != nil { finish(nil) } })
            read(Data())
            queue.asyncAfter(deadline: .now() + 6) { finish(nil) }
        }

        let lines = String(decoding: reply ?? Data(), as: UTF8.self).split(whereSeparator: \.isNewline)
        guard let ip = lines.first(where: { $0.hasPrefix("ip=") })?.dropFirst(3) else { return nil }
        let country = lines.first { $0.hasPrefix("loc=") }?.dropFirst(4) ?? "?"
        return Answer(ip: String(ip), country: String(country), usedTunnel: usedTunnel)
    }

    /// The best interface that is not a tunnel.
    static func physicalInterface() async -> NWInterface? {
        await physical(in: interfaces())
    }

    static func physical(in interfaces: [NWInterface]) -> NWInterface? {
        // Choose by type. A path monitor that prohibits tunnels still lists them, and lists them first.
        interfaces.first { [.wiredEthernet, .wifi, .cellular].contains($0.type) }
    }

    /// The interfaces macOS can use now, best first. Includes tunnels.
    static func interfaces() async -> [NWInterface] {
        let monitor = NWPathMonitor()
        defer { monitor.cancel() }
        return await withCheckedContinuation { continuation in
            nonisolated(unsafe) var waiting: CheckedContinuation<[NWInterface], Never>? = continuation
            monitor.pathUpdateHandler = { path in
                waiting?.resume(returning: path.availableInterfaces)
                waiting = nil
            }
            monitor.start(queue: DispatchQueue(label: "interfaces"))
        }
    }
}
