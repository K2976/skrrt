// Early test of the main risk: can a connection tied to one interface avoid, or stay in, the VPN?
// It is an ordinary program. It does not show what the extension sees.
// Addresses are printed as labels (IP-1, IP-2), so the output is safe to share.
import Foundation
import Network

let queue = DispatchQueue(label: "route-check")
var labels: [String: String] = [:]

func label(_ ip: String) -> String {
    if labels[ip] == nil { labels[ip] = "IP-\(labels.count + 1)" }
    return labels[ip] ?? ip
}

func path(_ monitor: NWPathMonitor) async -> NWPath {
    await withCheckedContinuation { continuation in
        monitor.pathUpdateHandler = { path in
            monitor.pathUpdateHandler = nil
            continuation.resume(returning: path)
        }
        monitor.start(queue: queue)
    }
}

/// Opens one TLS connection, tied to an interface if given, and returns the IP address the server saw.
func seenAddress(_ host: String, through interface: NWInterface?) async -> String {
    let tls = NWProtocolTLS.Options()
    sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, "one.one.one.one")
    let parameters = NWParameters(tls: tls)
    parameters.requiredInterface = interface
    let connection = NWConnection(host: NWEndpoint.Host(host), port: 443, using: parameters)
    defer { connection.cancel() }
    let reply: Data? = await withCheckedContinuation { continuation in
        // Everything here runs on one queue, so the first result wins.
        nonisolated(unsafe) var waiting: CheckedContinuation<Data?, Never>? = continuation
        @Sendable func finish(_ data: Data?) { waiting?.resume(returning: data); waiting = nil }
        connection.stateUpdateHandler = { if case .failed = $0 { finish(nil) } }
        connection.start(queue: queue)
        let request = "GET /cdn-cgi/trace HTTP/1.1\r\nHost: one.one.one.one\r\nConnection: close\r\n\r\n"
        connection.send(content: Data(request.utf8), completion: .contentProcessed { if $0 != nil { finish(nil) } })
        @Sendable func read(_ soFar: Data) {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, done, error in
                let all = soFar + (data ?? Data())
                if done || error != nil { finish(all) } else { read(all) }
            }
        }
        read(Data())
        queue.asyncAfter(deadline: .now() + 6) { finish(nil) }
    }
    let lines = String(decoding: reply ?? Data(), as: UTF8.self).split(whereSeparator: \.isNewline)
    guard let ip = lines.first(where: { $0.hasPrefix("ip=") }) else { return "no connection" }
    let country = lines.first { $0.hasPrefix("loc=") }?.dropFirst(4) ?? "?"
    return "\(label(String(ip.dropFirst(3)))) (\(country))"
}

let routes = RouteFinder.mainRoutes()
print("VPN:                \(routes.tunnel.map { "on, \($0), IPv6 in tunnel: \(routes.tunnelHasIPv6 ? "yes" : "no")" } ?? "off")")

let everything = await path(NWPathMonitor())
let physicalPath = await path(NWPathMonitor(prohibitedInterfaceTypes: [.other, .loopback]))
let physical = physicalPath.availableInterfaces.first
let tunnel = routes.tunnel.flatMap { name in everything.availableInterfaces.first { $0.name == name } }
print("Physical interface: \(physical.map { "\($0.name) (\($0.type))" } ?? "none found")")
if routes.tunnel != nil, tunnel == nil { print("Problem: the Network framework does not list the tunnel") }

for (family, host) in [("IPv4", "1.1.1.1"), ("IPv6", "2606:4700:4700::1111")] {
    print("\(family) usual route:   \(await seenAddress(host, through: nil))")
    if let physical { print("\(family) tied to \(physical.name):  \(await seenAddress(host, through: physical))") }
    if let tunnel { print("\(family) tied to \(tunnel.name): \(await seenAddress(host, through: tunnel))") }
}
