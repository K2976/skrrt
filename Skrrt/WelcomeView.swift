import SkrrtCore
import SwiftUI

/// Shown once, before anything is installed.
struct WelcomeView: View {
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Every app picks its own turn")
                .font(.loud(.largeTitle))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 130, alignment: .bottomLeading)
                .padding(24)
                .background(TireMarkBackground())
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 18) {
                part("What Skrrt does") {
                    ForEach(Rule.allCases, id: \.self) { rule in
                        Label {
                            Text("**\(rule.name):** \(rule.meaning)")
                        } icon: {
                            Image(systemName: rule.symbol).frame(width: 20)
                        }
                    }
                }
                part("Why macOS asks for approval") {
                    Text("To see which app opens a connection, Skrrt needs a system extension. macOS only allows that after you say yes. You can take it back at any time.")
                }
                part("What Skrrt cannot do") {
                    ForEach(KnownLimits.all.prefix(3), id: \.self) { Text($0) }
                }
            }
            .padding(.horizontal, 24)

            Button("Let's go", action: done)
                .buttonStyle(PillButtonStyle(look: .paint))
                .keyboardShortcut(.defaultAction)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding([.horizontal, .bottom], 24)
        }
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func part(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            content().fixedSize(horizontal: false, vertical: true)
        }
    }
}
