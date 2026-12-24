// Early test of the main risk: can a connection tied to one interface avoid, or stay in, the VPN?
// It is an ordinary program. It does not show what the extension sees.
// Addresses are printed as labels (IP-1, IP-2), so the output is safe to share.
import Foundation
import Network

var labels: [String: String] = [:]

@MainActor func check(_ host: String, through interface: NWInterface?) async -> String {
    guard let answer = await AddressCheck.run(host: host, through: interface) else { return "no connection" }
    let label = labels[answer.ip] ?? "IP-\(labels.count + 1)"
    labels[answer.ip] = label
    let isTiedToPhysical = interface.map { $0.type != .other } ?? false
    let warning = isTiedToPhysical && answer.usedTunnel ? ", but macOS sent it through the tunnel" : ""
    return "\(label) (\(answer.country))\(warning)"
}

let routes = RouteFinder.mainRoutes()
let physical = await AddressCheck.physicalInterface()
let everything = await AddressCheck.interfaces()
let tunnel = routes.tunnel.flatMap { name in everything.first { $0.name == name } }

print("VPN:                \(routes.tunnel.map { "on, \($0), IPv6 in tunnel: \(routes.tunnelHasIPv6 ? "yes" : "no")" } ?? "off")")
print("Physical interface: \(physical.map { "\($0.name) (\($0.type))" } ?? "none found")")
if let physical {
    print("Kill switch check:  \(RouteFinder.isForcedIntoTunnel(physical.name) ? "macOS forces \(physical.name) into the tunnel" : "\(physical.name) is free")")
}
if routes.tunnel != nil, tunnel == nil { print("Problem: the Network framework does not list the tunnel") }

for (family, host) in [("IPv4", "1.1.1.1"), ("IPv6", "2606:4700:4700::1111")] {
    print("\(family) usual route: \(await check(host, through: nil))")
    for interface in [physical, tunnel].compactMap({ $0 }) {
        print("\(family) tied to \(interface.name): \(await check(host, through: interface))")
    }
}
