import SwiftUI

enum Theme {
    static let background = Color(red: 0.04, green: 0.08, blue: 0.11)
    static let card = Color(red: 0.10, green: 0.15, blue: 0.18)
    static let mint = Color(red: 0.35, green: 0.85, blue: 0.62)
    static let sky = Color(red: 0.36, green: 0.66, blue: 0.98)
    static let amber = Color(red: 0.98, green: 0.72, blue: 0.33)
    static let rose = Color(red: 0.96, green: 0.47, blue: 0.52)

    static func color(for focus: Advice.Focus) -> Color {
        switch focus {
        case .restore: return rose
        case .move: return mint
        case .hydrate: return sky
        case .maintain: return amber
        }
    }

    static func icon(for focus: Advice.Focus) -> String {
        switch focus {
        case .restore: return "moon.zzz.fill"
        case .move: return "figure.walk"
        case .hydrate: return "drop.fill"
        case .maintain: return "checkmark.seal.fill"
        }
    }

    static func name(for focus: Advice.Focus) -> String {
        switch focus {
        case .restore: return "补觉优先"
        case .move: return "活动优先"
        case .hydrate: return "补水优先"
        case .maintain: return "维持节奏"
        }
    }
}

struct CardBackground: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.card)
            )
    }
}

extension View {
    func card(padding: CGFloat = 18) -> some View {
        modifier(CardBackground(padding: padding))
    }
}
