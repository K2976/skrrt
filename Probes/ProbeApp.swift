import Combine
import SwiftUI

@main
enum Main {
    static func main() async {
        // "--once" prints one round and quits, so scripts can use the probe without a window.
        if CommandLine.arguments.contains("--once") {
            for line in await ProbeRound.run() { print(line.text) }
        } else {
            ProbeApp.main()
        }
    }
}

struct ProbeApp: App {
    @StateObject private var log = ProbeLog()

    var body: some Scene {
        WindowGroup {
            VStack(alignment: .leading, spacing: 12) {
                Text(ProbeLog.name).font(.title.bold())
                ForEach(log.latest, id: \.check) { line in
                    LabeledContent(line.check, value: line.result)
                }
                Text("Log file: \(ProbeLog.file.path)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .textSelection(.enabled)
            .padding(24)
            .frame(width: 460)
            .task { await log.run() }
        }
        .windowResizability(.contentSize)
    }
}

@MainActor
final class ProbeLog: ObservableObject {
    static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Probe"
    // Outside the repository, because the log holds real IP addresses.
    static let file = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/Skrrt/\(name).log")

    @Published private(set) var latest: [ProbeLine] = []

    func run() async {
        try? FileManager.default.createDirectory(
            at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: Self.file.path) {
            FileManager.default.createFile(atPath: Self.file.path, contents: nil)
        }
        let handle = try? FileHandle(forWritingTo: Self.file)
        _ = try? handle?.seekToEnd()
        while !Task.isCancelled {
            // Rounds start every 2 seconds even if the last one is still waiting.
            Task {
                let lines = await ProbeRound.run()
                latest = lines
                let text = lines.map { $0.text + "\n" }.joined()
                try? handle?.write(contentsOf: Data(text.utf8))
            }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
        }
    }
}
