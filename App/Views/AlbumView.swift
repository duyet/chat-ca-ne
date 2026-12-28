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
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: room.isNarrow ? 3 : 5), spacing: 10) {
                    ForEach(Dish.all, id: \.self) { dish in
                        let isCooked = cooked.contains(dish.id)
                        VStack(spacing: 2) {
                            DishPicture(dish: dish, isCooked: isCooked).frame(height: 66)
                            Text(isCooked ? dish.name : "???")
                                .rounded(.caption, .heavy)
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
        }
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
                Text(tr("secret.\(secret.rawValue).riddle")).rounded(.caption)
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
