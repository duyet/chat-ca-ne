import GameCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room

    var body: some View {
        Page(title: tr("settings.title"), setting: .home) {
            VStack(spacing: 10) {
                toggle("music", "music.note", \.musicOn)
                toggle("sound", "speaker.wave.2.fill", \.soundOn)
                toggle("voices", "bubble.left.fill", \.voicesOn)
                toggle("haptics", "iphone.radiowaves.left.and.right", \.hapticsOn)
                list(
                    "language", "globe", Language.allCases, name: \.name,
                    Binding(get: { Strings.shared.language }, set: { model.choose($0) }))
                list(
                    "sass", "theatermasks.fill", Sass.allCases, name: { tr("sass.\($0.rawValue)") },
                    Binding(get: { model.progress.sass }, set: { sass in model.update { $0.sass = sass } }))
                if model.saveFailed {
                    Text(tr("settings.saveFailed")).rounded(.subheadline).foregroundStyle(Color.chili)
                }
            }
            .rounded(.headline)
            .tint(.lime)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: 520)
            .scrolls(room.height < 440)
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
            label(name, icon)
        }
        .frame(minHeight: 45)
        .accessibilityIdentifier("switch-\(name)")
    }

    /// One row with what is chosen. The rest opens over it.
    private func list<Choice: Hashable>(
        _ id: String, _ icon: String, _ all: [Choice], name: @escaping (Choice) -> String, _ choice: Binding<Choice>
    ) -> some View {
        Menu {
            Picker(tr("settings.\(id)"), selection: choice) {
                ForEach(all, id: \.self) { Text(name($0)).tag($0) }
            }
        } label: {
            HStack(spacing: 8) {
                label(id, icon)
                Spacer()
                Text(name(choice.wrappedValue)).lineLimit(1).foregroundStyle(Color.chili)
                Image(systemName: "chevron.up.chevron.down").foregroundStyle(Color.chili)
            }
            .foregroundStyle(Color.ink)
            .frame(minHeight: 45)
            .contentShape(.rect)
        }
        .accessibilityLabel(tr("settings.\(id)"))
        .accessibilityValue(name(choice.wrappedValue))
        .accessibilityIdentifier("list-\(id)")
    }

    private func label(_ name: String, _ icon: String) -> some View {
        Label(tr("settings.\(name)"), systemImage: icon).lineLimit(2).multilineTextAlignment(.leading).minimumScaleFactor(0.8)
    }
}
