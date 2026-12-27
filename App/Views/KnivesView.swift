import GameCore
import SwiftUI

struct KnivesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Chọn dao", setting: .stall) {
            HStack(spacing: 16) {
                ForEach(KnifeStyle.allCases, id: \.self) { knife in tile(knife) }
            }
        }
    }

    private func tile(_ knife: KnifeStyle) -> some View {
        let isOpen = model.progress.isUnlocked(knife)
        let isChosen = model.progress.knife == knife
        let note = isChosen ? "Đang dùng" : (isOpen ? "Chọn dao này" : "Xong \(knife.levelsNeeded) màn để mở")
        return Button {
            model.update { $0.choose(knife) }
            model.feedback.play(.chop)
        } label: {
            VStack(spacing: 8) {
                Image(decorative: Art.texture("knife-\(knife.rawValue)").cgImage(), scale: 2)
                    .resizable()
                    .scaledToFit()
                    .rotationEffect(.degrees(35))
                    .frame(maxHeight: 170)
                    .opacity(isOpen ? 1 : 0.35)
                Text(knife.name).rounded(.title3, .heavy)
                Text(note).rounded(.subheadline)
            }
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
    }
}
