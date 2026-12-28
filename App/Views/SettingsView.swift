import GameCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room

    var body: some View {
        Page(title: tr("settings.title"), setting: .home) {
            Sides(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    toggle("music", "music.note", \.musicOn)
                    toggle("sound", "speaker.wave.2.fill", \.soundOn)
                    toggle("voices", "bubble.left.fill", \.voicesOn)
                    toggle("haptics", "iphone.radiowaves.left.and.right", \.hapticsOn)
                    if model.saveFailed {
                        Text(tr("settings.saveFailed")).rounded(.footnote).foregroundStyle(Color.chili)
                    }
                    Text(tr("settings.private")).rounded(.caption, .medium)
                }
                .padding(16)
                .frame(maxWidth: room.isNarrow ? .infinity : 236)
                .card()
                VStack(alignment: .leading, spacing: 7) {
                    Text(tr("settings.language")).accessibilityAddTraits(.isHeader)
                    languages
                    Text(tr("settings.sass")).padding(.top, 4).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 6) {
                        ForEach(Sass.allCases, id: \.self) { sass in
                            choice(tr("sass.\(sass.rawValue)"), isOn: model.progress.sass == sass, id: "sass-\(sass.rawValue)") {
                                model.update { $0.sass = sass }
                            }
                        }
                    }
                    Text(tr("sass.\(model.progress.sass.rawValue).about")).rounded(.caption, .medium)
                }
                .padding(14)
                .card()
            }
            .scrolls(room.isShort)
            .rounded(.headline)
            .tint(.lime)
        }
    }

    private var languages: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: room.isNarrow ? 3 : (room.width < 650 ? 4 : 5)), spacing: 6) {
            ForEach(Language.allCases, id: \.self) { language in
                choice(language.name, isOn: Strings.shared.language == language, id: "language-\(language.rawValue)") {
                    model.choose(language)
                }
            }
        }
    }

    private func choice(_ name: String, isOn: Bool, id: String, _ action: @escaping () -> Void) -> some View {
        Button {
            action()
            model.feedback.play(.tap)
        } label: {
            Text(name)
                .rounded(.subheadline, .heavy)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(isOn ? Color.white : Color.ink)
                .padding(.horizontal, 5)
                .frame(maxWidth: .infinity, minHeight: 45)
                .background(isOn ? Color.chili : Color.white.opacity(0.6), in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2))
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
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
            Label(tr("settings.\(name)"), systemImage: icon).lineLimit(2).minimumScaleFactor(0.8)
        }
        .accessibilityIdentifier("switch-\(name)")
    }
}
