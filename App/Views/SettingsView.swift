import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Cài đặt") {
            VStack(alignment: .leading, spacing: 18) {
                Toggle(
                    "Âm thanh",
                    isOn: Binding(
                        get: { model.progress.soundOn },
                        set: { on in
                            model.update { $0.soundOn = on }
                            model.feedback.play(.tap)
                        }))
                Toggle(
                    "Rung",
                    isOn: Binding(
                        get: { model.progress.hapticsOn },
                        set: { on in
                            model.update { $0.hapticsOn = on }
                            model.feedback.play(.chop)
                        }))
                Text("Kỷ lục chỉ lưu trên máy này. Game không cần mạng, không quảng cáo.")
                    .rounded(.subheadline, .medium)
                if model.saveFailed {
                    Text("Chưa lưu được. Kiểm tra dung lượng trống của máy.")
                        .rounded(.subheadline).foregroundStyle(Color.chili)
                }
            }
            .rounded(.title3)
            .tint(.lime)
            .padding(24)
            .frame(maxWidth: 480)
            .card()
        }
    }
}
