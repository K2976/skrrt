import Foundation
import Network

struct ProbeLine: Sendable {
    let time: Date
    let check: String
    let result: String

    var text: String { "\(time.formatted(.iso8601)) | \(check) | \(result)" }
}

/// One round of new connections. Each check reports the IP address the other side saw.
enum ProbeRound {
    static let timeout: TimeInterval = 5
    static let failed = "no connection"

    static func run() async -> [ProbeLine] {
        let time = Date()
        async let ipv4 = web("https://1.1.1.1/cdn-cgi/trace")
        async let ipv6 = web("https://[2606:4700:4700::1111]/cdn-cgi/trace")
        async let name = web("https://one.one.one.one/cdn-cgi/trace")
        async let udp4 = stun(.v4)
        async let udp6 = stun(.v6)
        return await [
            ProbeLine(time: time, check: "TCP IPv4", result: ipv4),
            ProbeLine(time: time, check: "TCP IPv6", result: ipv6),
            ProbeLine(time: time, check: "TCP by name", result: name),
            ProbeLine(time: time, check: "UDP IPv4", result: udp4),
            ProbeLine(time: time, check: "UDP IPv6", result: udp6),
        ]
    }

    private static func web(_ address: String) async -> String {
        guard let url = URL(string: address) else { return failed }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = timeout
        configuration.timeoutIntervalForResource = timeout
        // A new session each time, so an old connection is never used again.
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, _) = try? await session.data(from: url) else { return failed }
        let line = String(decoding: data, as: UTF8.self).split(separator: "\n").first { $0.hasPrefix("ip=") }
        return line.map { String($0.dropFirst(3)) } ?? failed
    }

    /// Asks a public STUN server for our address over UDP (RFC 8489).
    private static func stun(_ version: NWProtocolIP.Options.Version) async -> String {
        let parameters = NWParameters.udp
        (parameters.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options)?.version = version
        let connection = NWConnection(host: "stun.cloudflare.com", port: 3478, using: parameters)
        defer { connection.cancel() }

        let transaction = Data((0..<12).map { _ in UInt8.random(in: 0...255) })
        let request = Data([0x00, 0x01, 0x00, 0x00, 0x21, 0x12, 0xA4, 0x42]) + transaction
        let reply: Data? = await withCheckedContinuation { continuation in
            let once = Once(continuation)
            connection.stateUpdateHandler = { if case .failed = $0 { once.finish(nil) } }
            connection.start(queue: .global())
            connection.send(content: request, completion: .contentProcessed { if $0 != nil { once.finish(nil) } })
            connection.receiveMessage { data, _, _, _ in once.finish(data) }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { once.finish(nil) }
        }
        return reply.flatMap { mappedAddress(in: [UInt8]($0), request: [UInt8](request)) } ?? failed
    }

    /// Reads the XOR-MAPPED-ADDRESS field (type 0x0020). The address is XORed with request bytes 4 to 19.
    static func mappedAddress(in reply: [UInt8], request: [UInt8]) -> String? {
        guard reply.count >= 20, request.count == 20, reply[4..<20] == request[4..<20] else { return nil }
        var index = 20
        while index + 4 <= reply.count {
            let type = Int(reply[index]) << 8 | Int(reply[index + 1])
            let length = Int(reply[index + 2]) << 8 | Int(reply[index + 3])
            let value = index + 4
            guard value + length <= reply.count else { return nil }
            if type == 0x0020, length == 8 || length == 20 {
                let bytes = Data((0..<(length - 4)).map { reply[value + 4 + $0] ^ request[4 + $0] })
                return length == 8 ? IPv4Address(bytes)?.debugDescription : IPv6Address(bytes)?.debugDescription
            }
            index = value + (length + 3) / 4 * 4
        }
        return nil
    }
}

/// Lets several callbacks race to finish one continuation.
private final class Once: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Data?, Never>?

    init(_ continuation: CheckedContinuation<Data?, Never>) { self.continuation = continuation }

    func finish(_ value: Data?) {
        lock.lock()
        let waiting = continuation
        continuation = nil
        lock.unlock()
        waiting?.resume(returning: value)
    }
}
