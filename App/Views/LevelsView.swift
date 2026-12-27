import GameCore
import SwiftUI

struct LevelsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Chọn màn") {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                    ForEach(Level.all) { level in tile(level) }
                }
                .padding(.bottom, 8)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func tile(_ level: Level) -> some View {
        let isOpen = model.progress.isUnlocked(level: level.id)
        let best = model.progress.best[level.id]
        return Button {
            model.go(to: .game(level.id))
        } label: {
            VStack(spacing: 2) {
                if isOpen {
                    Text("\(level.id)").rounded(.title, .black)
                } else {
                    Image(systemName: "lock.fill").font(.title2)
                }
                Text(level.title).rounded(.footnote).lineLimit(2).multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                Text(best.map { "\($0.time.tenths) giây" } ?? " ").rounded(.footnote, .heavy)
                    .foregroundStyle(Color.chili)
            }
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 118)
            .card()
            .opacity(isOpen ? 1 : 0.6)
        }
        .disabled(!isOpen)
        .accessibilityLabel(label(level, isOpen: isOpen, best: best))
        .accessibilityIdentifier("level-\(level.id)")
    }

    private func label(_ level: Level, isOpen: Bool, best: Record?) -> String {
        var text = "Màn \(level.id), \(level.title)"
        if !isOpen { text += ", chưa mở" }
        if let best { text += ", nhanh nhất \(best.time.tenths) giây, \(best.misses) nhát hụt" }
        return text
    }
}
