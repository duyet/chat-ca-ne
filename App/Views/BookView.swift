import GameCore
import SwiftUI

/// The fish book: who was caught, what was cooked, and what is still a secret.
struct BookView: View {
    enum Section: String, CaseIterable {
        case fish, foods, dishes, secrets

        var icon: String {
            switch self {
            case .fish: "fish.fill"
            case .foods: "carrot.fill"
            case .dishes: "fork.knife"
            case .secrets: "questionmark"
            }
        }
    }

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.room) private var room
    @State private var section = Section.fish
    @State private var kind = FishKind.ro
    @State private var knocks = 0

    var body: some View {
        Page(title: tr("book.title"), setting: .river) {
            Sides {
                strip(10) {
                    ForEach(Section.allCases, id: \.self) { sectionButton($0) }
                    Spacer(minLength: 0)
                }
                switch section {
                case .fish:
                    strip(6) {
                        ForEach(FishKind.allCases, id: \.self) { tab($0) }
                    }
                    .frame(maxWidth: room.isNarrow ? .infinity : 104)
                    page
                case .foods: FoodPage()
                case .dishes: DishAlbum()
                case .secrets: SecretsPage()
                }
            }
        }
    }

    /// Down the side of the page, or along the top of it.
    private func strip(_ spacing: Double, @ViewBuilder _ content: () -> some View) -> some View {
        let layout = room.isNarrow ? AnyLayout(HStackLayout(spacing: spacing)) : AnyLayout(VStackLayout(spacing: spacing))
        return layout { content() }
    }

    private func sectionButton(_ one: Section) -> some View {
        Button {
            section = one
            model.feedback.play(.tap)
        } label: {
            Image(systemName: one.icon)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(section == one ? Color.white : Color.ink)
                .frame(width: 52, height: 52)
                .background(section == one ? Color.chili : Color.cream, in: .rect(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.ink, lineWidth: 3))
        }
        .accessibilityLabel(tr("book.\(one.rawValue)"))
        .accessibilityAddTraits(section == one ? .isSelected : [])
        .accessibilityIdentifier("book-\(one.rawValue)")
    }

    private func tab(_ tab: FishKind) -> some View {
        let isCaught = model.progress.hasCaught(tab)
        return Button {
            kind = tab
            model.feedback.play(.tap)
        } label: {
            picture(tab)
                .padding(6)
                .frame(maxWidth: .infinity, minHeight: 45, maxHeight: 74)
                .background(kind == tab ? Color.cream : Color.cream.opacity(0.65), in: .rect(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(kind == tab ? Color.chili : Color.ink, lineWidth: kind == tab ? 4 : 2.5))
        }
        .accessibilityLabel(isCaught ? tab.name : tr("book.unknown"))
        .accessibilityAddTraits(kind == tab ? .isSelected : [])
        .accessibilityIdentifier("fish-\(tab.rawValue)")
    }

    /// A dark shape until it is caught.
    private func picture(_ kind: FishKind) -> some View {
        Image("\(kind.rawValue)-whole")
            .resizable()
            .renderingMode(model.progress.hasCaught(kind) ? .original : .template)
            .scaledToFit()
            .foregroundStyle(Color.ink.opacity(0.7))
    }

    private var page: some View {
        let isCaught = model.progress.hasCaught(kind)
        let levels = Level.all.filter { $0.fish.contains { $0.kind == kind } }.map { "\($0.id)" }
        return Sides(spacing: 16) {
            picture(kind)
                .frame(maxWidth: room.isWide ? 330 : 210)
                .contentShape(.rect)
                .onTapGesture { knock() }
                .id(kind)
                .transition(calm ? .opacity : .scale(scale: 0.7).combined(with: .opacity))
            VStack(alignment: .leading, spacing: 7) {
                Text(isCaught ? kind.name : "???").rounded(.title, .black).accessibilityAddTraits(.isHeader)
                if isCaught {
                    Text(tr("fish.\(kind.rawValue).who")).rounded(.subheadline)
                    fact(tr("book.dodge"), tr("fish.\(kind.rawValue).dodge"))
                    fact(tr("book.tip"), tr("fish.\(kind.rawValue).tip"))
                } else {
                    Text(tr("book.locked")).rounded(.subheadline)
                }
                Text(tr("book.levels", levels.joined(separator: ", "))).rounded(.footnote).opacity(0.75)
            }
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
        .animation(.spring(duration: 0.3, bounce: calm ? 0 : 0.4), value: kind)
    }

    /// Knocking on the boss's shadow, or on the boss, long enough wakes it up.
    private func knock() {
        guard kind == .ho else { return }
        knocks += 1
        model.feedback.play(.chop, pitch: 0.7)
        if knocks == 10 {
            model.feedback.speak(.ho, .laugh)
            model.discover(.knock)
        }
    }

    private func fact(_ name: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).rounded(.footnote, .black).foregroundStyle(Color.chili)
            Text(text).rounded(.subheadline, .heavy).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
