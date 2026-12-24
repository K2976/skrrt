import Darwin

/// Which interfaces hold the main routes right now. Never store this: ask again after every network change.
nonisolated struct MainRoutes: Equatable {
    /// The tunnel that holds the whole IPv4 internet, or nil if no VPN is on.
    let tunnel: String?
    /// False when IPv6 would leave outside the tunnel or has no route.
    let tunnelHasIPv6: Bool
}

nonisolated enum RouteFinder {
    // One address in each half of IPv4, because some VPNs add 0.0.0.0/1 and 128.0.0.0/1
    // instead of replacing the default route.
    private static let lowerHalf = "9.9.9.9"
    private static let upperHalf = "198.51.100.1"
    private static let ipv6 = "2606:4700:4700::1111"

    static func mainRoutes() -> MainRoutes {
        guard let lower = interface(toward: lowerHalf), lower.isTunnel,
              let upper = interface(toward: upperHalf), upper.name == lower.name
        else { return MainRoutes(tunnel: nil, tunnelHasIPv6: false) }
        return MainRoutes(tunnel: lower.name, tunnelHasIPv6: interface(toward: ipv6)?.name == lower.name)
    }

    /// True if macOS would send a connection tied to this interface through a tunnel anyway.
    /// A VPN's own kill switch does that.
    static func isForcedIntoTunnel(_ interface: String) -> Bool {
        self.interface(toward: lowerHalf, tiedTo: interface)?.isTunnel == true
    }

    /// Asks the kernel which interface it would use. Connecting a UDP socket sends no packets.
    /// This skips the IPv6 default routes that idle utun interfaces always have.
    /// - Parameter tiedTo: an interface to tie the socket to. Only for IPv4 addresses.
    static func interface(toward address: String, tiedTo: String? = nil) -> (name: String, isTunnel: Bool)? {
        var hints = addrinfo()
        hints.ai_flags = AI_NUMERICHOST
        hints.ai_socktype = SOCK_DGRAM
        var list: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(address, "443", &hints, &list) == 0, let target = list?.pointee else { return nil }
        defer { freeaddrinfo(list) }

        let descriptor = socket(target.ai_family, SOCK_DGRAM, 0)
        guard descriptor >= 0 else { return nil }
        defer { close(descriptor) }
        if let tiedTo {
            var index = if_nametoindex(tiedTo)
            guard index != 0, setsockopt(descriptor, IPPROTO_IP, IP_BOUND_IF, &index,
                                         socklen_t(MemoryLayout.size(ofValue: index))) == 0 else { return nil }
        }
        guard connect(descriptor, target.ai_addr, target.ai_addrlen) == 0 else { return nil }

        var local = sockaddr_storage()
        var length = socklen_t(MemoryLayout<sockaddr_storage>.size)
        let localHost: String? = withUnsafeMutablePointer(to: &local) { storage in
            storage.withMemoryRebound(to: sockaddr.self, capacity: 1) { pointer in
                getsockname(descriptor, pointer, &length) == 0 ? hostString(pointer) : nil
            }
        }
        guard let localHost else { return nil }

        var interfaces: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaces) == 0 else { return nil }
        defer { freeifaddrs(interfaces) }
        for entry in sequence(first: interfaces, next: { $0?.pointee.ifa_next }) {
            guard let item = entry?.pointee, let pointer = item.ifa_addr,
                  pointer.pointee.sa_family == sa_family_t(target.ai_family),
                  hostString(pointer) == localHost
            else { continue }
            return (String(cString: item.ifa_name), item.ifa_flags & UInt32(IFF_POINTOPOINT) != 0)
        }
        return nil
    }

    private static func hostString(_ address: UnsafePointer<sockaddr>) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let result = getnameinfo(
            address, socklen_t(address.pointee.sa_len),
            &buffer, socklen_t(buffer.count), nil, 0, NI_NUMERICHOST
        )
        return result == 0 ? String(cString: buffer) : nil
    }
}
