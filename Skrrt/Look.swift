import SwiftUI

/// Two tire marks taking a fast right turn. Used in the app icon and behind the status.
struct TireMarks: Shape {
    func path(in rect: CGRect) -> Path {
        // Drawn on a 64 by 64 grid.
        let scale = min(rect.width, rect.height) / 64
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * scale, y: rect.minY + y * scale)
        }
        var path = Path()
        for (y, x, radius) in [(19.0, 47.0, 20.0), (33.0, 33.0, 8.0)] {
            path.move(to: point(0, y))
            path.addArc(tangent1End: point(x, y), tangent2End: point(x, 64), radius: radius * scale)
            path.addLine(to: point(x, 64))
        }
        return path
    }

    /// The width of one tire mark for a drawing of this size.
    static func lineWidth(for size: CGFloat) -> CGFloat { size / 8 }
}

extension Color {
    /// Bright road paint. Always put black on it: white is not readable there.
    static let paint = Color(red: 1, green: 0.76, blue: 0.10)
}

extension Font {
    /// Wide and heavy, for the few words that should be loud.
    static func loud(_ style: Font.TextStyle) -> Font { .system(style).weight(.heavy).width(.expanded) }
}

/// The tire marks as a quiet background. They run off the right and bottom edges.
struct TireMarkBackground: View {
    var body: some View {
        Color.paint
            .overlay(alignment: .bottomTrailing) {
                TireMarks()
                    .stroke(.black.opacity(0.1), lineWidth: TireMarks.lineWidth(for: 200))
                    .frame(width: 200, height: 200)
                    .scaleEffect(x: -1)
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// The app's pill button.
struct PillButtonStyle: ButtonStyle {
    enum Look {
        /// Black, for painted surfaces.
        case rubber
        /// Only a line, for the second choice on a painted surface.
        case outline
        /// Painted, for everywhere else.
        case paint
    }

    var look = Look.rubber
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .foregroundStyle(look == .rubber ? .white : .black)
            .background {
                switch look {
                case .rubber: Capsule().fill(.black)
                // Two filled shapes, because a stroked capsule draws small corners at its ends.
                case .outline: Capsule().fill(.black).overlay(Capsule().fill(Color.paint).padding(2))
                case .paint: Capsule().fill(Color.paint)
                }
            }
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.5)
    }
}
