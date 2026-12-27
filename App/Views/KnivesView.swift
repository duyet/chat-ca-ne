import GameCore
import SwiftUI

struct KnivesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: tr("knives.title"), setting: .stall, showsScales: true) {
            HStack(spacing: 16) {
                ForEach(KnifeStyle.allCases, id: \.self) { knife in tile(knife) }
            }
        }
    }

    private func tile(_ knife: KnifeStyle) -> some View {
        let isOpen = model.progress.cook.owns(knife)
        let isChosen = model.progress.knife == knife
        let note = isChosen ? tr("knives.chosen") : (isOpen ? tr("knives.choose") : tr("knives.locked", knife.cookLevel))
        return Button {
            model.update { $0.choose(knife) }
            model.feedback.play(.chop)
        } label: {
            VStack(spacing: 6) {
                Art.image("knife-\(knife.rawValue)")
                    .resizable()
                    .scaledToFit()
                    .rotationEffect(.degrees(35))
                    .frame(maxHeight: 150)
                    .opacity(isOpen ? 1 : 0.35)
                Text(knife.name).rounded(.title3, .heavy)
                Text(tr("knife.\(knife.rawValue).about")).rounded(.caption).multilineTextAlignment(.center)
                Text(note).rounded(.subheadline, .heavy).foregroundStyle(Color.chili)
            }
            .minimumScaleFactor(0.75)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .card()
            .overlay {
                if isChosen { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.chili, lineWidth: 6) }
            }
        }
        .disabled(!isOpen)
        .accessibilityLabel("\(knife.name), \(note)")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier("knife-\(knife.rawValue)")
    }
}
