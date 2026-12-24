import AppKit
import Combine
import SkrrtCore

/// The apps on this Mac and the user's choice for each one.
final class AppModel: ObservableObject {
    enum RulesProblem: Equatable {
        case usedLastGoodCopy, rulesLost, notSaved
    }

    @Published private(set) var apps: [InstalledApp]
    @Published private(set) var rules: RuleBook
    @Published private(set) var rulesProblem: RulesProblem?
    /// Apps that were open when their rule changed. Old connections may still use the old route.
    @Published private(set) var needRestart: Set<AppIdentity> = []
    /// Newest first.
    @Published private(set) var recent: [AppIdentity] = []

    private let store: RuleStore
    private var observers: Set<AnyCancellable> = []

    static let rulesFile = URL.applicationSupportDirectory.appending(path: "Skrrt/rules.json")

    init(store: RuleStore = RuleStore(file: AppModel.rulesFile), apps: [InstalledApp] = []) {
        self.store = store
        self.apps = apps
        let loaded = store.load()
        rules = loaded.rules
        switch loaded.warning {
        case .usedLastGoodCopy: rulesProblem = .usedLastGoodCopy
        case .rulesLost: rulesProblem = .rulesLost
        case nil: rulesProblem = nil
        }

        let center = NSWorkspace.shared.notificationCenter
        center.publisher(for: NSWorkspace.didActivateApplicationNotification)
            .sink { [weak self] in self?.noteUse(of: Self.bundleID(in: $0)) }
            .store(in: &observers)
        center.publisher(for: NSWorkspace.didTerminateApplicationNotification)
            .sink { [weak self] in self?.noteQuit(of: Self.bundleID(in: $0)) }
            .store(in: &observers)
    }

    func loadApps() async {
        apps = await Task.detached(priority: .userInitiated) { AppCatalog.scan() }.value
        if recent.isEmpty {
            let open = Set(NSWorkspace.shared.runningApplications
                .filter { $0.activationPolicy == .regular }.compactMap(\.bundleIdentifier))
            recent = Array(apps.filter { $0.canHaveRule && open.contains($0.bundleID ?? "") }.map(\.id).prefix(5))
        }
    }

    func set(_ rule: Rule, for ids: Set<AppIdentity>, protectionIsOn: Bool) {
        let targets = apps.filter { ids.contains($0.id) && $0.canHaveRule && rules[$0.id] != rule }
        guard !targets.isEmpty else { return }
        var changed = rules
        for app in targets { changed[app.id] = rule }
        guard save(changed) else { return }
        if protectionIsOn {
            let open = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
            needRestart.formUnion(targets.filter { open.contains($0.bundleID ?? "") }.map(\.id))
        }
    }

    func resetAllRules() {
        if save(RuleBook()) { needRestart = [] }
    }

    func count(_ rule: Rule) -> Int {
        apps.filter { $0.canHaveRule && rules[$0.id] == rule }.count
    }

    func app(_ id: AppIdentity) -> InstalledApp? {
        apps.first { $0.id == id }
    }

    /// A rule only takes effect once it is safely stored, so the screen never shows a rule that is not saved.
    private func save(_ changed: RuleBook) -> Bool {
        do {
            try store.save(changed)
            rules = changed
            rulesProblem = nil
            return true
        } catch {
            rulesProblem = .notSaved
            return false
        }
    }

    private func noteUse(of bundleID: String?) {
        guard let app = apps.first(where: { $0.bundleID == bundleID && $0.canHaveRule }) else { return }
        recent = Array(([app.id] + recent.filter { $0 != app.id }).prefix(5))
    }

    private func noteQuit(of bundleID: String?) {
        guard let app = apps.first(where: { $0.bundleID == bundleID }) else { return }
        needRestart.remove(app.id)
    }

    private static func bundleID(in note: Notification) -> String? {
        (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
    }
}
