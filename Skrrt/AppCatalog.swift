import Foundation
import SkrrtCore

nonisolated struct InstalledApp: Identifiable, Hashable, Sendable {
    let id: AppIdentity
    let name: String
    let url: URL
    let bundleID: String?
    /// False for software on the never-touch list, such as VPN apps and FaceTime.
    let canHaveRule: Bool
}

nonisolated enum AppCatalog {
    private static let folders = ["/Applications", "/System/Applications"]

    /// Reads every app and its signature. Takes about a second, so do not call it on the main thread.
    static func scan() -> [InstalledApp] {
        var found: [AppIdentity: InstalledApp] = [:]
        for folder in folders {
            for url in appURLs(in: URL(fileURLWithPath: folder), levels: 2) {
                guard let process = SourceProcess(appAt: url.path), process.role != .skrrt,
                      url.standardizedFileURL != Bundle.main.bundleURL.standardizedFileURL,
                      found[process.identity] == nil
                else { continue }
                found[process.identity] = InstalledApp(
                    id: process.identity,
                    name: url.deletingPathExtension().lastPathComponent,
                    // The real place, so Safari's icon has no shortcut arrow.
                    url: url.resolvingSymlinksInPath(),
                    bundleID: Bundle(url: url)?.bundleIdentifier,
                    canHaveRule: process.role == .app
                )
            }
        }
        return found.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Some apps sit one folder deeper, such as those in Utilities.
    private static func appURLs(in folder: URL, levels: Int) -> [URL] {
        // Hidden items count too: in /Applications, Safari is a hidden link to its real place.
        let items = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        return items.filter { !$0.lastPathComponent.hasPrefix(".") }.flatMap { item -> [URL] in
            if item.pathExtension.lowercased() == "app" { return [item] }
            let isFolder = (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
            return isFolder && levels > 1 ? appURLs(in: item, levels: levels - 1) : []
        }
    }
}
