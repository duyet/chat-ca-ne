import GameCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Cài đặt", setting: .home) {
            VStack(alignment: .leading, spacing: 14) {
                toggle("Nhạc nền", "music.note", \.musicOn)
                toggle("Âm thanh", "speaker.wave.2.fill", \.soundOn)
                toggle("Rung", "iphone.radiowaves.left.and.right", \.hapticsOn)
                Text("Kỷ lục chỉ lưu trên máy này. Game không cần mạng, không quảng cáo.")
                    .rounded(.subheadline, .medium)
                if model.saveFailed {
                    Text("Chưa lưu được. Kiểm tra dung lượng trống của máy.")
                        .rounded(.subheadline).foregroundStyle(Color.chili)
                }
            }
            .rounded(.title3)
            .tint(.lime)
            .padding(20)
            .frame(maxWidth: 480)
            .card()
        }
    }

    private func toggle(_ name: String, _ icon: String, _ key: WritableKeyPath<GameCore.Progress, Bool>) -> some View {
        Toggle(
            isOn: Binding(
                get: { model.progress[keyPath: key] },
                set: { on in
                    model.update { $0[keyPath: key] = on }
                    model.feedback.play(.tap)
                })
        ) {
            Label(name, systemImage: icon)
        }
    }
}
