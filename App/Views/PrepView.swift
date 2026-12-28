import GameCore
import SwiftUI

/// Before a level: who waits there, what lies there, what the customer wants,
/// and what the cook takes along.
struct PrepView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    let play: Play
    /// The tool whose words show below the row.
    @State private var shown: Tool?

    private var level: Level { Level.find(play.level) ?? Level.all[0] }

    var body: some View {
        Page(title: level.label, setting: level.setting, parent: .levels) {
            VStack(spacing: 10) {
                Sides(alignment: .top) {
                    enemy.scrolls(!room.isNarrow).card()
                    kit.scrolls(!room.isNarrow).card()
                }
                .frame(maxHeight: room.isNarrow ? nil : 460)
                .scrolls(room.isNarrow)
                Button { model.go(to: .game(play)) } label: { Label(tr("prep.start"), systemImage: "fork.knife").padding(.horizontal, 20) }
                    .buttonStyle(ChunkyButton())
                    .accessibilityIdentifier("start")
                    .padding(.bottom, 5)
            }
        }
    }

    // MARK: The level

    private var enemy: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(level.title).rounded(.headline, .black).foregroundStyle(Color.chili).lineLimit(1).minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 10) {
                ForEach(kinds, id: \.kind) { kind, count in
                    HStack(spacing: 3) {
                        Image("\(kind.rawValue)-whole").resizable().scaledToFit().frame(maxWidth: 74, maxHeight: 40)
                        Text(verbatim: "×\(count)").rounded(.subheadline, .heavy).fixedSize()
                    }
                    .accessibilityElement()
                    .accessibilityLabel("\(kind.name) ×\(count)")
                }
            }
            ForEach(roles, id: \.self) { role in
                line(Art.image(role.picture), Text(role.name + ": ").foregroundStyle(Color.chili) + Text(tr("role.\(role.rawValue).about")))
            }
            let foods = play.isHard ? level.toppings + level.hardToppings : level.toppings
            if !foods.isEmpty {
                HStack(spacing: 5) {
                    ForEach(unique(foods), id: \.self) { Art.image("top-\($0.rawValue)").resizable().scaledToFit().frame(maxWidth: 34, maxHeight: 30) }
                }
                .accessibilityElement()
                .accessibilityLabel(unique(foods).map(\.name).joined(separator: ", "))
            }
            HStack(spacing: 8) {
                OrderIcon(order: level.order).frame(width: 26, height: 26)
                (Text(tr("order.title") + ": ").foregroundStyle(Color.chili) + Text(level.order.text)).rounded(.subheadline, .heavy)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            line(Image(systemName: "lightbulb.fill"), Text(rule))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func line(_ picture: Image, _ text: Text) -> some View {
        HStack(spacing: 8) {
            picture.resizable().scaledToFit().frame(width: 26, height: 26).accessibilityHidden(true)
            text.rounded(.footnote, .heavy).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    /// The one thing to know, the same as the first hint in the game.
    private var rule: String { tr(level.teaches.map { "technique.\($0.rawValue).how" } ?? "level.\(level.id).hint") }

    private var kinds: [(kind: FishKind, count: Int)] {
        unique(level.fish.map(\.kind)).map { kind in (kind, level.fish.count { $0.kind == kind }) }
    }

    private var roles: [Role] { Role.allCases.filter(Set(level.roles.values).contains) }

    private func unique<One: Hashable>(_ all: [One]) -> [One] {
        var seen: Set<One> = []
        return all.filter { seen.insert($0).inserted }
    }

    // MARK: The kit

    private var kit: some View {
        VStack(alignment: .leading, spacing: 8) {
            title(tr("menu.knives"), Text(model.progress.knife.name))
            HStack(spacing: 8) {
                ForEach(KnifeStyle.allCases.filter(model.progress.cook.owns), id: \.self) { knife in
                    slot(
                        Art.image(knife.picture(model.progress.cook.upgrades(of: knife))), angle: 50, isOn: model.progress.knife == knife,
                        label: knife.name, id: "knife-\(knife.rawValue)"
                    ) { model.update { $0.choose(knife) } }
                }
            }
            if play.isHard {
                Text(tr("prep.hard")).rounded(.footnote, .heavy).fixedSize(horizontal: false, vertical: true)
            } else {
                let taken = model.progress.tools
                title(tr("prep.tools"), Text(verbatim: "\(taken.count)/\(Tool.most)"))
                HStack(spacing: 8) {
                    ForEach(Tool.allCases, id: \.self) { tool in
                        let isOwned = model.progress.owns(tool)
                        slot(
                            Art.image(tool.picture), isOn: taken.contains(tool), lock: isOwned ? nil : tool.level,
                            label: isOwned ? tool.name : "\(tool.name), \(tr("prep.locked", tool.level))", id: "tool-\(tool.rawValue)"
                        ) {
                            shown = tool
                            model.update { $0.take(tool) }
                        }
                    }
                }
                about
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(_ name: String, _ value: Text) -> some View {
        HStack {
            Text(name).rounded(.headline, .black).foregroundStyle(Color.chili)
            Spacer()
            value.rounded(.subheadline, .heavy)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// What the tool does, or that two of them may come along.
    private var about: some View {
        words(for: shown ?? model.progress.tools.last).rounded(.footnote, .heavy).lineLimit(3, reservesSpace: true).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("tool-about")
    }

    private func words(for tool: Tool?) -> Text {
        guard let tool else { return Text(tr("prep.choose")) }
        guard model.progress.owns(tool) else { return Text(tr("prep.locked", tool.level)) }
        return Text(tool.name + ": ").foregroundStyle(Color.chili) + Text(tr("tool.\(tool.rawValue).about"))
    }

    private func slot(
        _ picture: Image, angle: Double = 0, isOn: Bool, lock: Int? = nil, label: String, id: String, _ action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
            model.feedback.play(lock == nil ? .chop : .tap)
        } label: {
            picture.resizable().scaledToFit().rotationEffect(.degrees(angle)).padding(angle == 0 ? 7 : 3)
                .opacity(lock == nil ? 1 : 0.3)
                .frame(maxWidth: 62, minHeight: 50, maxHeight: 50)
                .frame(minWidth: 45)
                .overlay {
                    if let lock {
                        VStack(spacing: 0) {
                            Image(systemName: "lock.fill")
                            Text("\(lock)")
                        }
                        .rounded(.caption, .black)
                    }
                }
                .foregroundStyle(Color.ink)
                .background(isOn ? Color(UIColor(hex: 0xFFE27A)) : Color.white.opacity(0.7), in: .rect(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(isOn ? Color.chili : Color.ink, lineWidth: isOn ? 4 : 2.5))
                .overlay(alignment: .topTrailing) {
                    if isOn {
                        Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette).foregroundStyle(.white, Color.chili)
                            .font(.system(size: 17, weight: .black)).offset(x: 5, y: -5)
                    }
                }
        }
        .accessibilityLabel(label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}
