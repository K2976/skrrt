import SwiftUI

/// One warning above the app list. The status card itself says when the extension is off.
struct Notice: Identifiable {
    let id: String
    let title: String
    let text: String

    static func current(
        killSwitch: NetworkStatus.KillSwitchEffect?, problem: AppModel.RulesProblem?, appsToRestart: [String]
    ) -> [Notice] {
        var notices: [Notice] = []
        switch problem {
        case .rulesLost:
            notices.append(Notice(
                id: "lost", title: "Your rules could not be loaded",
                text: "Both copies are damaged. All apps are on Normal now, so set your VPN and Block apps again."))
        case .usedLastGoodCopy:
            notices.append(Notice(
                id: "copy", title: "Your rules file was damaged",
                text: "Skrrt is using the last good copy. Check that your choices below are right."))
        case .notSaved:
            notices.append(Notice(
                id: "save", title: "Your last change was not saved",
                text: "Skrrt could not write its rules file. The app still has its old rule. Check that your disk has free space."))
        case nil: break
        }
        // Remove this once the extension applies rules.
        notices.append(Notice(
            id: "early", title: "Rules are not applied yet",
            text: "This early build saves your choices but does not control any traffic."))
        if let killSwitch { notices.append(.killSwitch(killSwitch)) }
        if !appsToRestart.isEmpty {
            notices.append(Notice(
                id: "restart", title: "Quit and reopen \(appsToRestart.formatted(.list(type: .and)))",
                text: "Connections that were already open may still use the old route."))
        }
        return notices
    }

    /// Also shown in the menu bar.
    static func killSwitch(_ effect: NetworkStatus.KillSwitchEffect) -> Notice {
        switch effect {
        case .normalAppsUseVPN:
            Notice(
                id: "kill", title: "Normal apps are using the VPN",
                text: "Your VPN app's own kill switch sends everything through the VPN. Turn it off in the VPN app if Normal apps should use your normal connection.")
        case .normalAppsHaveNoInternet:
            Notice(
                id: "kill", title: "Normal apps have no internet",
                text: "Your VPN app's own kill switch is probably blocking them. Turn it off in the VPN app if you want Normal apps to work.")
        }
    }
}

struct NoticeView: View {
    let notice: Notice

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .accessibilityLabel("Warning")
            VStack(alignment: .leading, spacing: 2) {
                Text(notice.title).font(.headline)
                Text(notice.text).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
