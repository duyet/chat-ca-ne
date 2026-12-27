import GameCore
import SwiftUI

/// A chunky button that sinks when pressed.
struct ChunkyButton: ButtonStyle {
    var color = Color.chili
    var ink = Color.white
    /// Narrower, for three buttons in a row.
    var slim = false

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed ? 4.0 : 0
        configuration.label
            .font(.system(.title3, design: .rounded, weight: .heavy))
            .foregroundStyle(ink)
            .padding(.horizontal, slim ? 13 : 22)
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

/// One of the game's places as a full-screen picture behind a menu page.
struct Scenery: View {
    let setting: Setting

    var body: some View {
        Color.clear
            .overlay { Image("\(setting.rawValue)-back").resizable().scaledToFill() }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// A menu page: a back button, a title and the content.
struct Page<Content: View>: View {
    @Environment(AppModel.self) private var model
    let title: String
    let setting: Setting
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Scenery(setting: setting)
            VStack(spacing: 12) {
                HStack {
                    RoundIcon(name: "chevron.left", label: "Quay lại") { model.go(to: .menu) }
                    Spacer()
                    PageTitle(title)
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

struct PageTitle: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title).rounded(.title2, .black)
            .padding(.horizontal, 24)
            .frame(minHeight: 48)
            .foregroundStyle(Color.ink)
            .background(Color.cream, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
            .accessibilityAddTraits(.isHeader)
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
