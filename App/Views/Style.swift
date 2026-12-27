import GameCore
import SwiftUI

/// A chunky button that sinks when pressed.
struct ChunkyButton: ButtonStyle {
    var color = Color.chili
    var ink = Color.white

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed ? 4.0 : 0
        configuration.label
            .font(.system(.title3, design: .rounded, weight: .heavy))
            .foregroundStyle(ink)
            .padding(.horizontal, 22)
            .frame(minHeight: 48)
            .background(color, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
            .offset(y: down)
            .background(Capsule().fill(Color.ink).offset(y: 5))
    }
}

/// A cream card with a dark outline.
struct Card: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.ink)
            .background(Color.cream, in: .rect(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.ink, lineWidth: 3))
    }
}

extension View {
    func card() -> some View { modifier(Card()) }

    func rounded(_ style: Font.TextStyle, _ weight: Font.Weight = .bold) -> some View {
        font(.system(style, design: .rounded, weight: weight))
    }
}

/// The tiled wall behind every menu page.
struct KitchenWall: View {
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(Palette.tile)))
            var lines = Path()
            for x in stride(from: 0, through: size.width, by: 66) {
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: 33, through: size.height, by: 66) {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(lines, with: .color(Color(Palette.tileLine)), lineWidth: 3)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A menu page: a back button, a title and the content.
struct Page<Content: View>: View {
    @Environment(AppModel.self) private var model
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            KitchenWall()
            VStack(spacing: 12) {
                HStack {
                    RoundIcon(name: "chevron.left", label: "Quay lại") { model.go(to: .menu) }
                    Spacer()
                    Text(title).rounded(.title, .heavy).foregroundStyle(Color.cream)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Color.clear.frame(width: 48, height: 48)
                }
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
        }
    }
}

struct RoundIcon: View {
    let name: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Color.ink)
                .frame(width: 48, height: 48)
                .background(Color.cream, in: .circle)
                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 3))
        }
        .accessibilityLabel(label)
    }
}

extension Double {
    /// "12,3" with the Vietnamese decimal comma.
    var tenths: String {
        formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "vi_VN")))
    }
}

extension KnifeStyle {
    var name: String {
        switch self {
        case .thep: "Dao thép"
        case .tre: "Dao cán tre"
        case .vang: "Dao vàng"
        }
    }
}
