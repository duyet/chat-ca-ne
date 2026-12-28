import GameCore
import SwiftUI

/// The practice board: every technique, one at a time, with nothing to lose.
struct PracticeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room

    var body: some View {
        Page(title: tr("practice.title"), setting: .home) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: room.isNarrow ? 2 : 4), spacing: 8) {
                ForEach(Technique.allCases.sorted { $0.level < $1.level }, id: \.self) { tile($0) }
            }
            .padding(.horizontal, 4)
            .scrolls(room.isShort)
        }
    }

    private func tile(_ technique: Technique) -> some View {
        let isOpen = model.progress.isUnlocked(level: technique.level)
        let isKnown = model.progress.techniques.contains(technique.rawValue)
        return Button {
            model.go(to: .game(Play(practice: technique)))
        } label: {
            VStack(spacing: 5) {
                Image(systemName: isOpen ? technique.icon : "lock.fill")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(isKnown ? Color.chili : Color.ink)
                    .frame(height: 30)
                Text(technique.name).rounded(.headline, .black).lineLimit(1)
                Text(isOpen ? tr("technique.\(technique.rawValue).how") : tr("practice.locked", technique.level))
                    .rounded(.caption)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
            .minimumScaleFactor(0.75)
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 112, maxHeight: 150)
            .card()
        }
        .disabled(!isOpen)
        .opacity(isOpen ? 1 : 0.7)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("practice-\(technique.rawValue)")
    }
}
