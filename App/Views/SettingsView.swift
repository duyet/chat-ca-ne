import GameCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    /// The list that is open: "language" or "sass".
    @State private var opened: String?

    var body: some View {
        Page(title: tr("settings.title"), setting: .home) {
            VStack(spacing: isLow ? 0 : 10) {
                toggle("music", "music.note", \.musicOn)
                toggle("sound", "speaker.wave.2.fill", \.soundOn)
                toggle("voices", "bubble.left.fill", \.voicesOn)
                toggle("haptics", "iphone.radiowaves.left.and.right", \.hapticsOn)
                row("language", "globe", Strings.shared.language.name)
                row("sass", "theatermasks.fill", tr("sass.\(model.progress.sass.rawValue)"))
                if model.saveFailed {
                    Text(tr("settings.saveFailed")).rounded(.subheadline).foregroundStyle(Color.chili)
                }
            }
            .rounded(.headline)
            .tint(.lime)
            .padding(.horizontal, 20)
            .padding(.vertical, isLow ? 7 : 14)
            .frame(maxWidth: 520)
            .scrolls(isLow)
            .card()
        }
        .accessibilityHidden(opened != nil)
        .overlay { if let opened { choices(opened) } }
    }

    /// A phone on its side: all six rows just fit.
    private var isLow: Bool { room.height < 440 }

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

    /// One row with what is chosen. The rest opens over the page.
    private func row(_ name: String, _ icon: String, _ value: String) -> some View {
        Button { open(name) } label: {
            HStack(spacing: 8) {
                label(name, icon)
                Spacer()
                Text(value).lineLimit(1).foregroundStyle(Color.chili)
                Image(systemName: "chevron.right").foregroundStyle(Color.chili)
            }
            .foregroundStyle(Color.ink)
            .frame(minHeight: 45)
            .contentShape(.rect)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(tr("settings.\(name)"))
        .accessibilityValue(value)
        .accessibilityIdentifier("list-\(name)")
    }

    private func open(_ list: String?) {
        opened = list
        model.feedback.play(.tap)
    }

    private func choices(_ name: String) -> some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { open(nil) }.accessibilityHidden(true)
            VStack(spacing: 10) {
                HStack {
                    Text(tr("settings.\(name)")).rounded(.title3, .black).lineLimit(2).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                    Spacer()
                    RoundIcon(name: "xmark", label: tr("back"), id: "close") { open(nil) }
                }
                if name == "language" {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: room.isNarrow ? 2 : 3), spacing: 8) {
                        ForEach(Language.allCases, id: \.self) { one in
                            choice(one.name, isOn: Strings.shared.language == one, id: "language-\(one.rawValue)") { model.choose(one) }
                        }
                    }
                } else {
                    ForEach(Sass.allCases, id: \.self) { one in
                        choice(tr("sass.\(one.rawValue)"), isOn: model.progress.sass == one, id: "sass-\(one.rawValue)") {
                            model.update { $0.sass = one }
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: 520)
            .card()
            .padding(12)
        }
        .accessibilityAddTraits(.isModal)
    }

    private func choice(_ text: String, isOn: Bool, id: String, _ action: @escaping () -> Void) -> some View {
        Button {
            action()
            open(nil)
        } label: {
            Text(text).rounded(.headline).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(isOn ? Color.white : Color.ink)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(isOn ? Color.chili : Color.white.opacity(0.7), in: .rect(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color.ink, lineWidth: 2.5))
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func label(_ name: String, _ icon: String) -> some View {
        Label(tr("settings.\(name)"), systemImage: icon).lineLimit(2).multilineTextAlignment(.leading).minimumScaleFactor(0.8)
    }
}
