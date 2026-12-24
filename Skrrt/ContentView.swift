//
//  ContentView.swift
//  Skrrt
//
//  Created by Kartik on 25-12-2026.
//

import SkrrtCore
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var controller: ExtensionController
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var network: NetworkStatus
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State var search = ""
    @State private var filter: Rule?
    @State var selection: Set<AppIdentity> = []

    var body: some View {
        VStack(spacing: 12) {
            StatusCard(hasRules: !model.rules.rules.isEmpty)
            ForEach(notices) { NoticeView(notice: $0) }
            HStack(spacing: 10) {
                ForEach(Rule.allCases, id: \.self) { filterButton($0) }
            }
            appList
        }
        .padding([.horizontal, .top], 16)
        .frame(minWidth: 620, minHeight: 680)
        .searchable(text: $search, prompt: "Search apps")
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: model.rules)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: filter)
    }

    private var notices: [Notice] {
        Notice.current(
            killSwitchSeemsOn: network.killSwitchSeemsOn, problem: model.rulesProblem,
            appsToRestart: model.needRestart.compactMap { model.app($0)?.name }.sorted()
        )
    }

    // MARK: Filter

    private func filterButton(_ rule: Rule) -> some View {
        let isOn = filter == rule
        return Button {
            filter = isOn ? nil : rule
        } label: {
            HStack {
                Image(systemName: isOn ? "checkmark" : rule.symbol).frame(width: 20)
                Text(rule.name)
                Spacer()
                Text(model.count(rule), format: .number).monospacedDigit()
            }
            .font(.loud(.title3))
            .padding(14)
            .foregroundStyle(isOn ? Color(nsColor: .windowBackgroundColor) : .primary)
            .background(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.quaternary.opacity(0.6)),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(rule.meaning)
        .accessibilityLabel("\(rule.name), \(model.count(rule)) apps")
        .accessibilityHint(isOn ? "Shows all apps again" : "Shows only these apps")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: List

    private var shown: [InstalledApp] {
        model.apps.filter { app in
            (search.isEmpty || app.name.localizedCaseInsensitiveContains(search))
                && (filter == nil || (app.canHaveRule && model.rules[app.id] == filter))
        }
    }

    @ViewBuilder private var appList: some View {
        let settable = shown.filter(\.canHaveRule)
        let withRule = settable.filter { model.rules[$0.id] != .normal }
        let onNormal = settable.filter { model.rules[$0.id] == .normal }
        let leftAlone = shown.filter { !$0.canHaveRule }

        if model.apps.isEmpty {
            ProgressView("Rounding up your apps").frame(maxHeight: .infinity)
        } else if shown.isEmpty {
            emptyList.frame(maxHeight: .infinity)
        } else {
            List(selection: $selection) {
                section("Apps with a rule", withRule)
                section(withRule.isEmpty ? "All apps" : "Everything else", onNormal)
                section("Always left alone", leftAlone)
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .safeAreaInset(edge: .bottom) { if selectedApps.count > 1 { bulkBar } }
        }
    }

    @ViewBuilder private func section(_ title: String, _ apps: [InstalledApp]) -> some View {
        if !apps.isEmpty {
            Section(title) {
                ForEach(apps) { app in
                    AppRow(app: app, rule: ruleBinding(app.id))
                }
            }
        }
    }

    private var emptyList: some View {
        VStack(spacing: 8) {
            Text(search.isEmpty ? "Empty lane" : "No tire marks here").font(.loud(.title2))
            Text(search.isEmpty ? "No app is set to \(filter?.name ?? "this") yet." : "No app matches “\(search)”.")
                .foregroundStyle(.secondary)
            if filter != nil { Button("Show all apps") { filter = nil } }
        }
    }

    // MARK: Changing rules

    private var selectedApps: Set<AppIdentity> {
        selection.intersection(shown.filter(\.canHaveRule).map(\.id))
    }

    private var bulkBar: some View {
        HStack(spacing: 10) {
            Text("\(selectedApps.count) apps selected").font(.headline)
            Spacer()
            ForEach(Array(Rule.allCases.enumerated()), id: \.element) { index, rule in
                Button { set(rule, for: selectedApps) } label: { Label(rule.name, systemImage: rule.symbol) }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
                    .help("Set the selected apps to \(rule.name) (Command \(index + 1))")
            }
        }
        .controlSize(.large)
        .padding(12)
        .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.separator))
        .padding(.bottom, 12)
    }

    private func ruleBinding(_ id: AppIdentity) -> Binding<Rule> {
        Binding { model.rules[id] } set: { set($0, for: [id]) }
    }

    private func set(_ rule: Rule, for ids: Set<AppIdentity>) {
        model.set(rule, for: ids, protectionIsOn: controller.state == .on)
    }
}

struct AppRow: View {
    let app: InstalledApp
    @Binding var rule: Rule

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                .resizable()
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
            Text(app.name).font(.title3)
            Spacer()
            if app.canHaveRule {
                Picker("Rule for \(app.name)", selection: $rule) {
                    ForEach(Rule.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .help(rule.meaning)
            } else {
                Text("Always left alone").foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
