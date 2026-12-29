import GameCore
import SwiftUI

/// All the dishes: every fish in every taste, with what was chopped beside it.
struct DishAlbum: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room

    var body: some View {
        let cooked = model.progress.dishes
        VStack(spacing: 6) {
            Text(tr("book.dishes.count", cooked.count, Dish.all.count)).rounded(.headline, .black)
                .accessibilityIdentifier("dishes")
            Text(tr("share.tally", model.progress.tally.misses, model.progress.tally.worstLosingStreak)).rounded(.subheadline).opacity(0.75)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: room.isNarrow ? 3 : 5), spacing: 10) {
                    ForEach(Dish.all, id: \.self) { dish in
                        let isCooked = cooked.contains(dish.id)
                        VStack(spacing: 2) {
                            DishPicture(dish: dish, isCooked: isCooked).frame(height: 66)
                            Text(isCooked ? dish.name : "???")
                                .rounded(.subheadline, .heavy)
                                .multilineTextAlignment(.center)
                                .lineLimit(2, reservesSpace: true)
                                .minimumScaleFactor(0.75)
                        }
                        .accessibilityElement()
                        .accessibilityLabel(isCooked ? dish.name : tr("book.dish.unknown"))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
    }
}

/// The fish on a plate, decorated with the toppings of its taste.
struct DishPicture: View {
    let dish: Dish
    /// Only a shape until it was cooked once.
    var isCooked = true

    var body: some View {
        GeometryReader { space in
            let width = min(space.size.width, space.size.height * 1.5)
            ZStack {
                Art.image("plate").resizable().scaledToFit().frame(width: width)
                Image("\(dish.kind.rawValue)-whole").resizable()
                    .renderingMode(isCooked ? .original : .template)
                    .scaledToFit()
                    .frame(width: width * 0.68)
                    .foregroundStyle(Color.ink.opacity(0.4))
                if isCooked {
                    ForEach(Array(garnish.enumerated()), id: \.offset) { i, topping in
                        Art.image("top-\(topping.rawValue)").resizable().scaledToFit()
                            .frame(width: width * 0.17)
                            .rotationEffect(.degrees(Double(i) * 50 - 30))
                            .offset(x: width * Self.spots[i].x, y: width * Self.spots[i].y)
                    }
                }
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .accessibilityHidden(true)
    }

    private static let spots = [CGPoint(x: -0.24, y: 0.17), CGPoint(x: 0.27, y: 0.15), CGPoint(x: 0.03, y: 0.22)]

    private var garnish: [ToppingKind] {
        switch dish.flavour {
        case .plain: []
        case .hot: [.chilli, .chilli, .pepper]
        case .sour: [.lime, .tomato, .tomato]
        case .fresh: [.herbs, .herbs, .onion]
        case .rich: [.herbs, .sauce, .pepper]
        case .crisp: dish.kind == .chep ? [.lotus, .carrot, .herbs] : [.cucumber, .herbs, .cucumber]
        case .noodle: [.noodles, .herbs, .noodles]
        }
    }
}

/// What lies on the boards and what it does, the tools of the cook and the
/// tricks of the fish.
struct FoodPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room

    /// A player who has reached a level may read about what lies there.
    private func isKnown(_ kind: ToppingKind) -> Bool {
        kind == .golden
            ? model.progress.isUnlocked(level: 3)
            : (Level.all + Level.hidden).contains { ($0.toppings + $0.hardToppings).contains(kind) && model.progress.isUnlocked(level: $0.id) }
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: room.isNarrow ? 1 : (room.isWide ? 3 : 2)), spacing: 8) {
                ForEach(ToppingKind.allCases, id: \.self) { kind in
                    let isKnown = isKnown(kind)
                    row(
                        isKnown ? kind.name : "???", isKnown ? tr("topping.\(kind.rawValue).about") : tr("book.food.unknown"),
                        Art.image("top-\(kind.rawValue)"), isKnown: isKnown)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            Group {
                row(tr("feast.go"), tr("feast.hint"), Image("loc-whole"), isKnown: true)
                row(tr("order.title"), tr("guide.order"), Image(systemName: "star.bubble.fill"), isKnown: true)
            }
            .padding(.horizontal, 14)
            Text(tr("prep.tools")).rounded(.headline, .black).padding(.top, 8).accessibilityAddTraits(.isHeader)
            ForEach(Tool.allCases, id: \.self) { tool in
                let isKnown = model.progress.owns(tool)
                row(
                    isKnown ? tool.name : "???", isKnown ? tr("tool.\(tool.rawValue).about") : tr("prep.locked", tool.level),
                    Art.image(tool.picture), isKnown: isKnown)
            }
            .padding(.horizontal, 14)
            Text(tr("book.roles")).rounded(.headline, .black).padding(.top, 8).accessibilityAddTraits(.isHeader)
            ForEach(Role.allCases, id: \.self) { role in
                let isKnown = Level.all.contains { $0.roles.values.contains(role) && model.progress.isUnlocked(level: $0.id) }
                row(
                    isKnown ? role.name : "???", isKnown ? tr("role.\(role.rawValue).about") : tr("book.food.unknown"),
                    Art.image(role.picture), isKnown: isKnown)
            }
            .padding(.horizontal, 14)
            Text(tr("book.tricks")).rounded(.headline, .black).padding(.top, 8).accessibilityAddTraits(.isHeader)
            ForEach(Trick.allCases, id: \.self) { trick in
                let isKnown = model.progress.beatenTricks.contains(trick)
                row(
                    isKnown ? trick.name : "???", tr(isKnown || model.progress.seenTricks.contains(trick) ? "trick.\(trick.rawValue).how" : "trick.unknown"),
                    Art.image(trick.picture), isKnown: isKnown)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
        .accessibilityIdentifier("foods")
    }

    private func row(_ name: String, _ about: String, _ picture: Image, isKnown: Bool) -> some View {
        HStack(spacing: 10) {
            picture.resizable().renderingMode(isKnown ? .original : .template).scaledToFit()
                .foregroundStyle(Color.ink.opacity(0.4))
                .frame(width: 60, height: 46)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).rounded(.subheadline, .black).foregroundStyle(isKnown ? Color.chili : Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(about).rounded(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxHeight: .infinity)
        .background(Color.white.opacity(isKnown ? 0.8 : 0.35), in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.ink.opacity(isKnown ? 1 : 0.35), lineWidth: 2))
        .accessibilityElement(children: .combine)
    }
}

/// Every secret with its riddle. The name comes when it is found.
struct SecretsPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room

    var body: some View {
        let progress = model.progress
        VStack(spacing: 6) {
            Text(tr("book.secrets.count", progress.secrets.count, Secret.allCases.count)).rounded(.headline, .black)
                .accessibilityIdentifier("secrets")
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: room.isNarrow ? 1 : (room.isWide ? 3 : 2)), spacing: 8) {
                    ForEach(Secret.allCases, id: \.self) { row($0, isFound: progress.hasFound($0)) }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
    }

    private func row(_ secret: Secret, isFound: Bool) -> some View {
        HStack(spacing: 10) {
            SecretPicture(secret: secret, isFound: isFound).frame(width: 54, height: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(isFound ? secret.name : "???").rounded(.subheadline, .black)
                    .foregroundStyle(isFound ? Color.chili : Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(tr("secret.\(secret.rawValue).riddle")).rounded(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxHeight: .infinity)
        .background(Color.white.opacity(isFound ? 0.8 : 0.35), in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.ink.opacity(isFound ? 1 : 0.35), lineWidth: 2))
        .accessibilityElement(children: .combine)
    }
}

/// A picture, or its dark shape while the secret is still one.
struct SecretPicture: View {
    let secret: Secret
    let isFound: Bool

    var body: some View {
        Group {
            if let picture {
                picture.resizable().renderingMode(isFound ? .original : .template).scaledToFit()
            } else {
                Image(systemName: isFound ? symbol : "questionmark").font(.system(size: 26, weight: .black))
            }
        }
        .foregroundStyle(Color.ink.opacity(isFound ? 1 : 0.55))
        .accessibilityHidden(true)
    }

    private var picture: Image? {
        if let guise = Guise.allCases.first(where: { $0.secret == secret }) { return Image("\(guise.look)-whole") }
        return switch secret {
        case .duck, .bottle: Art.image(secret.rawValue)
        case .driedFish: Art.image("knife-kho")
        case .hotSour: Art.image("top-lime")
        case .dipping, .spiller: Art.image("top-sauce")
        case .salad: Art.image("top-herbs")
        case .bossMercy, .feast, .knock: Image("ho-whole")
        case .tickle, .comeback: Image("loc-whole")
        default: nil
        }
    }

    private var symbol: String {
        switch secret {
        case .mercy: "heart.fill"
        case .midnight: "moon.stars.fill"
        case .lumberjack: "tree.fill"
        case .lastChop: "hourglass.bottomhalf.filled"
        case .flawless: "wand.and.stars"
        case .lightning: "bolt.fill"
        case .showman: "theatermasks.fill"
        case .lefty: "arrow.left"
        case .monk: "leaf.fill"
        default: "sparkles"
        }
    }
}
