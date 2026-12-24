import Darwin

/// Where a connection wants to go.
public struct Destination: Sendable {
    public let isIPv6: Bool
    /// This Mac, the local network, or multicast.
    public let isLocal: Bool
    /// UDP ports used to set up IPsec VPNs.
    public let isVPNHandshake: Bool

    /// - Parameter host: an IP address, or a name if the app connected by name.
    public init(host: String, port: UInt16, isUDP: Bool) {
        isVPNHandshake = isUDP && (port == 500 || port == 4500)

        let address = String(host.prefix { $0 != "%" })
        var v4 = in_addr()
        var v6 = in6_addr()
        if inet_pton(AF_INET, address, &v4) == 1 {
            isIPv6 = false
            isLocal = Self.isLocalIPv4(withUnsafeBytes(of: v4) { Array($0) })
        } else if inet_pton(AF_INET6, address, &v6) == 1 {
            let bytes = withUnsafeBytes(of: v6) { Array($0) }
            // ::ffff:a.b.c.d is an IPv4 address written as IPv6.
            let isMapped = bytes[..<10].allSatisfy { $0 == 0 } && bytes[10] == 0xFF && bytes[11] == 0xFF
            isIPv6 = !isMapped
            isLocal = isMapped ? Self.isLocalIPv4(Array(bytes[12...])) : Self.isLocalIPv6(bytes)
        } else {
            let name = host.lowercased()
            isIPv6 = false
            isLocal = name == "localhost" || name.hasSuffix(".local") || name.hasSuffix(".local.")
        }
    }

    private static func isLocalIPv4(_ bytes: [UInt8]) -> Bool {
        switch (bytes[0], bytes[1]) {
        case (10, _), (127, _), (169, 254), (192, 168): true
        case (172, 16...31): true
        case (224...239, _): true
        default: bytes == [255, 255, 255, 255]
        }
    }

    private static func isLocalIPv6(_ bytes: [UInt8]) -> Bool {
        let isLoopback = bytes[..<15].allSatisfy { $0 == 0 } && bytes[15] == 1
        let isLinkLocal = bytes[0] == 0xFE && bytes[1] & 0xC0 == 0x80
        let isUniqueLocal = bytes[0] & 0xFE == 0xFC
        let isMulticast = bytes[0] == 0xFF
        return isLoopback || isLinkLocal || isUniqueLocal || isMulticast
    }
}
