import GameCore
import SwiftUI

/// The workshop: choose a knife and make it better with fish scales.
struct KnivesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.room) private var room
    @State private var shown: KnifeStyle?
    /// Grows with every upgrade, so the knife jumps.
    @State private var jumps = 0

    private var knife: KnifeStyle { shown ?? model.progress.knife }

    var body: some View {
        Page(title: tr("knives.title"), setting: .stall, showsScales: true) {
            Sides(spacing: 14) {
                tabs {
                    // The secret one shows only when it is there.
                    ForEach(KnifeStyle.allCases.filter { $0 != .kho || model.progress.cook.owns($0) }, id: \.self) { tab($0) }
                }
                bench
            }
            .frame(maxHeight: room.isNarrow ? 700 : 520)
            .scrolls(room.isShort)
        }
    }

    /// In a column beside the knife, or in a row above it.
    @ViewBuilder private func tabs(@ViewBuilder _ content: () -> some View) -> some View {
        if room.isNarrow {
            HStack(spacing: 8, content: content).frame(height: 84)
        } else {
            VStack(spacing: 8, content: content).frame(width: 120)
        }
    }

    private func tab(_ tab: KnifeStyle) -> some View {
        let isOpen = model.progress.cook.owns(tab)
        return Button {
            shown = tab
            model.feedback.play(.tap)
        } label: {
            HStack(spacing: 4) {
                Art.image(tab.picture(model.progress.cook.upgrades(of: tab)))
                    .resizable().scaledToFit().rotationEffect(.degrees(50)).frame(width: 60, height: 76)
                    .opacity(isOpen ? 1 : 0.35)
                if !isOpen {
                    Image(systemName: "lock.fill")
                } else if model.progress.knife == tab {
                    Image(systemName: "checkmark").foregroundStyle(Color.chili)
                }
            }
            .font(.system(size: 16, weight: .heavy))
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, minHeight: 45, maxHeight: 84)
            .background(knife == tab ? Color.cream : Color.cream.opacity(0.65), in: .rect(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(knife == tab ? Color.chili : Color.ink, lineWidth: knife == tab ? 4 : 2.5))
            .clipped()
        }
        .accessibilityLabel(tab.name)
        .accessibilityAddTraits(knife == tab ? .isSelected : [])
        .accessibilityIdentifier("knife-\(tab.rawValue)")
    }

    private var bench: some View {
        let cook = model.progress.cook
        let count = cook.upgrades(of: knife)
        let isOpen = cook.owns(knife)
        return Sides(spacing: 16) {
            Art.image(knife.picture(count))
                .resizable().scaledToFit()
                .rotationEffect(.degrees(28))
                .opacity(isOpen ? 1 : 0.35)
                .frame(maxWidth: 150, maxHeight: room.isNarrow ? 150 : 230)
                .phaseAnimator([1, 1.18, 1], trigger: jumps) { $0.scaleEffect(calm ? 1 : $1) } animation: { _ in .spring(duration: 0.2, bounce: 0.5) }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(knife.name).rounded(.title2, .black).accessibilityAddTraits(.isHeader)
                    Spacer()
                    HStack(spacing: 3) {
                        ForEach(0..<KnifeStyle.mostUpgrades, id: \.self) { i in
                            Circle().fill(i < count ? Color.chili : Color.ink.opacity(0.18))
                                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 2)).frame(width: 14)
                        }
                    }
                    .accessibilityElement()
                    .accessibilityLabel(tr("knives.upgrades", count, KnifeStyle.mostUpgrades))
                    .accessibilityAddTraits(.isStaticText)
                }
                Text(tr("knife.\(knife.rawValue).about")).rounded(.subheadline)
                ForEach(KnifeBar.allCases, id: \.self) { bar($0, count) }
                Spacer(minLength: 0)
                buttons(isOpen: isOpen)
            }
            .minimumScaleFactor(0.75)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
    }

    /// What it is now, and paler what the next upgrade makes of it.
    private func bar(_ bar: KnifeBar, _ count: Int) -> some View {
        let next = count < KnifeStyle.mostUpgrades ? bar.share(knife.kit(upgrades: count + 1)) : nil
        return HStack(spacing: 10) {
            Text(tr("knives.\(bar.rawValue)")).rounded(.footnote, .heavy).lineLimit(1).frame(width: 96, alignment: .leading)
            Bar(share: bar.share(knife.kit(upgrades: count)), next: next)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(tr("percent", Int(bar.share(knife.kit(upgrades: count)) * 100)))
    }

    private func buttons(isOpen: Bool) -> some View {
        let cook = model.progress.cook
        return HStack(spacing: 10) {
            if !isOpen {
                Label(tr("knives.locked", knife.cookLevel), systemImage: "lock.fill").rounded(.headline, .heavy)
            } else {
                Button(model.progress.knife == knife ? tr("knives.chosen") : tr("knives.choose")) {
                    model.update { $0.choose(knife) }
                    model.feedback.play(.chop)
                }
                .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
                .disabled(model.progress.knife == knife)
                .accessibilityIdentifier("choose")
                if let price = cook.price(of: knife) {
                    Button {
                        var worked = false
                        model.update { worked = $0.upgrade(knife) }
                        guard worked else { return }
                        jumps += 1
                        model.feedback.play(.upgrade)
                    } label: {
                        HStack(spacing: 5) {
                            Text(tr("knives.upgrade"))
                            Art.image("scale").resizable().scaledToFit().frame(width: 20)
                            Text("\(price)").monospacedDigit()
                        }
                    }
                    .buttonStyle(ChunkyButton(slim: true))
                    .opacity(cook.canUpgrade(knife) ? 1 : 0.5)
                    .disabled(!cook.canUpgrade(knife))
                    .accessibilityLabel("\(tr("knives.upgrade")), \(tr("scales.count", price))")
                    .accessibilityIdentifier("upgrade")
                } else {
                    Text(tr("knives.best")).rounded(.headline, .heavy)
                }
            }
        }
    }
}

/// What the workshop shows of a knife. Full is the best that any knife reaches.
private enum KnifeBar: String, CaseIterable {
    case speed, aim, power, trick

    func share(_ kit: Kit) -> Double {
        switch self {
        case .speed: (0.34 - kit.fallTime - kit.recoverTime) / (0.34 - 0.201)
        case .aim: (kit.aim - 0.85) / (1.18 - 0.85)
        case .power: (kit.strength - 0.6) / 1.4
        case .trick: Double(kit.feints) / 5
        }
    }
}

extension KnifeStyle {
    /// The look changes with the third and the fifth upgrade.
    func picture(_ upgrades: Int) -> String { "knife-\(rawValue)" + (upgrades >= 5 ? "-5" : (upgrades >= 3 ? "-3" : "")) }
}
