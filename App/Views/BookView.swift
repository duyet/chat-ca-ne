import GameCore
import SwiftUI

/// The fish book: who was caught, how it dodges and how to catch it.
struct BookView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var kind = FishKind.ro

    var body: some View {
        Page(title: tr("book.title"), setting: .river) {
            HStack(spacing: 14) {
                VStack(spacing: 6) {
                    ForEach(FishKind.allCases, id: \.self) { tab($0) }
                }
                .frame(width: 112)
                page
            }
        }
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
        return HStack(spacing: 16) {
            picture(kind)
                .frame(maxWidth: 230)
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

    private func fact(_ name: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).rounded(.footnote, .black).foregroundStyle(Color.chili)
            Text(text).rounded(.subheadline, .heavy).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
