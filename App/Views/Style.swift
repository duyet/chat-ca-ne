import GameCore
import SwiftUI

/// A chunky button that sinks when pressed.
struct ChunkyButton: ButtonStyle {
    var color = Color.chili
    var ink = Color.white
    /// Narrower, for a tight row.
    var slim = false
    /// The one thing to do on the screen.
    var big = false

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed ? 4.0 : 0
        configuration.label
            .font(.system(big ? .title : .title3, design: .rounded, weight: .heavy))
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, slim ? 13 : big ? 30 : 22)
            .frame(minHeight: big ? 62 : 48)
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
    var title = ""
    /// A page of the kitchen has its tabs in the place of a title.
    var kitchen: KitchenTab?
    let setting: Setting
    /// Shows the scales in the corner.
    var showsScales = false
    /// Where the back button leads.
    var parent = AppModel.Screen.menu
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Scenery(setting: setting)
            VStack(spacing: 12) {
                HStack {
                    RoundIcon(name: "chevron.left", label: tr("back"), id: "back") { model.go(to: parent) }
                    Spacer()
                    if let kitchen { KitchenTabs(tab: kitchen) } else { PageTitle(title) }
                    Spacer()
                    if showsScales {
                        ScaleCount(count: model.progress.cook.scales)
                    } else {
                        Color.clear.frame(width: 48, height: 48)
                    }
                }
                // Buttons and words keep their size on a big screen, so a page
                // does not need all of it.
                content.frame(maxWidth: 1060, maxHeight: 760).frame(maxWidth: .infinity, maxHeight: .infinity)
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
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { Face(name: name) }
            .accessibilityLabel(label)
            .accessibilityIdentifier(id)
    }

    struct Face: View {
        let name: String

        var body: some View {
            Image(systemName: name)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Color.ink)
                .frame(width: 48, height: 48)
                .background(Color.cream, in: .circle)
                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 3))
        }
    }
}

/// A few words in a small dark-edged capsule.
struct Chip: View {
    var icon: String?
    let text: String
    var color = Color.cream

    var body: some View {
        HStack(spacing: 5) {
            if let icon { Image(systemName: icon) }
            Text(text).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
        .rounded(.subheadline, .heavy)
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(color, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 2))
        .accessibilityElement(children: .combine)
    }
}

/// Fish scales, the money of the game.
struct ScaleCount: View {
    let count: Int

    var body: some View {
        HStack(spacing: 4) {
            Art.image("scale").resizable().scaledToFit().frame(width: 22)
            Text("\(count)").rounded(.headline, .heavy).monospacedDigit()
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .foregroundStyle(Color.ink)
        .background(Color.cream, in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .accessibilityElement()
        .accessibilityLabel(tr("scales.count", count))
        .accessibilityIdentifier("scales")
    }
}

/// A thick bar that fills from the left. `share` is 0 to 1.
struct Bar: View {
    let share: Double
    var next: Double?
    var color = Color.lime

    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.ink.opacity(0.18))
                if let next {
                    Capsule().fill(color.opacity(0.45)).frame(width: space.size.width * min(max(next, 0.06), 1))
                }
                Capsule().fill(color).frame(width: space.size.width * min(max(share, 0.06), 1))
                Capsule().strokeBorder(Color.ink, lineWidth: 2)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }
}

extension KnifeStyle {
    @MainActor var name: String { tr("knife.\(rawValue).name") }
}

extension FishKind {
    @MainActor var name: String { tr("fish.\(rawValue).name") }
}

extension ToppingKind {
    @MainActor var name: String { tr("topping.\(rawValue).name") }
}

extension Tool {
    @MainActor var name: String { tr("tool.\(rawValue).name") }
    /// Its picture, from design/props.mjs.
    var picture: String { self == .lid ? "trick-lid" : "tool-\(rawValue)" }
}

extension Role {
    @MainActor var name: String { tr("role.\(rawValue).name") }
    var picture: String { "role-\(rawValue)" }
}

extension Trick {
    @MainActor var name: String { tr("trick.\(rawValue).name") }
    var picture: String { self == .parry ? "parry-knife" : "trick-\(rawValue)" }
}

extension Technique {
    @MainActor var name: String { tr("technique.\(rawValue).name") }

    var icon: String {
        switch self {
        case .feint: "hand.raised.fill"
        case .perfect: "scope"
        case .angled: "line.diagonal"
        case .heavy: "hammer.fill"
        case .double: "arrow.uturn.left"
        case .corner: "rectangle.righthalf.inset.filled.arrow.right"
        case .slice: "wind"
        }
    }

    /// The level that shows it. The practice board opens with that level.
    var level: Int { Level.all.first { $0.teaches == self }?.id ?? 1 }
}

extension Level {
    @MainActor var title: String { tr("level.\(id).title") }
    /// The part that some fish plays here for the first time.
    var newRole: Role? {
        let known = Level.all.prefix(max(0, id - 1)).flatMap(\.roles.values)
        return roles.sorted { $0.key < $1.key }.map(\.value).first { !known.contains($0) }
    }

    /// "Level 5", or the name of a hidden one.
    @MainActor var label: String { secret == nil ? tr("level.number", id) : title }
}

extension Dish {
    @MainActor var name: String { tr("dish.\(id)") }
}

extension Secret {
    @MainActor var name: String { tr("secret.\(rawValue).name") }
}

extension Cook {
    /// Three levels share a title.
    @MainActor var title: String { tr("cook.title.\((level - 1) / 3)") }
}
