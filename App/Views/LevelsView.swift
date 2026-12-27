import GameCore
import SwiftUI

struct LevelsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Chọn màn", setting: .tet) {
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
            VStack(spacing: 0) {
                ZStack {
                    Color.clear.overlay { Image("\(level.setting.rawValue)-back").resizable().scaledToFill() }.clipped()
                    HStack(spacing: -14) {
                        ForEach(Array(level.fish.enumerated()), id: \.offset) { _, fish in
                            Image("\(fish.kind.rawValue)-whole").resizable().scaledToFit()
                        }
                    }
                    .padding(6)
                    if !isOpen {
                        Color.black.opacity(0.55)
                        Image(systemName: "lock.fill").font(.title2).foregroundStyle(Color.cream)
                    }
                }
                .frame(height: 74)
                .overlay(alignment: .topLeading) {
                    Text("\(level.id)")
                        .rounded(.headline, .black)
                        .foregroundStyle(Color.white)
                        .frame(minWidth: 28, minHeight: 28)
                        .background(Color.chili, in: .circle)
                        .overlay(Circle().strokeBorder(Color.ink, lineWidth: 2.5))
                        .padding(5)
                }
                Text(best.map { "\($0.time.tenths) giây" } ?? level.title)
                    .rounded(.footnote, .heavy)
                    .foregroundStyle(best == nil ? Color.ink : Color.chili)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, minHeight: 32)
                    .background(Color.cream)
            }
            .clipShape(.rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.ink, lineWidth: 3))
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
