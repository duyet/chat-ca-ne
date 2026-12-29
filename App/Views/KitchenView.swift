import GameCore
import SwiftUI

/// The kitchen: knives, skills, the fish book and the practice board, one tap
/// from each other.
struct KitchenView: View {
    let tab: KitchenTab

    var body: some View {
        switch tab {
        case .knives: KnivesView()
        case .skills: CookView()
        case .book: BookView()
        case .practice: PracticeView()
        }
    }
}

enum KitchenTab: String, CaseIterable {
    case knives, skills, book, practice

    @MainActor var name: String { tr("menu.\(rawValue)") }

    var icon: String {
        switch self {
        case .knives: "fork.knife"
        case .skills: "sparkles"
        case .book: "book.fill"
        case .practice: "target"
        }
    }
}

/// The tabs in the place of the title. With little room only the open one keeps
/// its name.
struct KitchenTabs: View {
    @Environment(AppModel.self) private var model
    let tab: KitchenTab

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row { _ in true }
            row { $0 == tab }
            row { _ in false }
        }
    }

    private func row(_ isNamed: @escaping (KitchenTab) -> Bool) -> some View {
        HStack(spacing: 6) {
            ForEach(KitchenTab.allCases, id: \.self) { button($0, isNamed: isNamed($0)) }
        }
    }

    private func button(_ one: KitchenTab, isNamed: Bool) -> some View {
        Button { model.go(to: .kitchen(one)) } label: {
            HStack(spacing: 6) {
                Image(systemName: one.icon)
                if isNamed { Text(one.name).lineLimit(1).fixedSize() }
            }
            .rounded(.subheadline, .black)
            .foregroundStyle(tab == one ? Color.white : Color.ink)
            .padding(.horizontal, isNamed ? 12 : 0)
            .frame(minWidth: 48, minHeight: 48)
            .background(tab == one ? Color.chili : Color.cream, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        }
        .accessibilityLabel(one.name)
        .accessibilityAddTraits(tab == one ? .isSelected : [])
        .accessibilityIdentifier("tab-\(one.rawValue)")
    }
}
