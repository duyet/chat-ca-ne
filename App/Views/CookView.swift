import GameCore
import SwiftUI

/// The cook's skills: three to learn next, and all of them one tap further.
struct CookView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    @State private var chosen = Skill.quick
    @State private var showsAll = false
    /// Chosen when the page opens, so a card stays where it is after a tap.
    @State private var suggested: [Skill] = []

    var body: some View {
        Page(kitchen: .skills, setting: .restaurant) {
            VStack(spacing: 10) {
                level
                if showsAll { tree } else { cards }
                if room.isNarrow { toggle.padding(.bottom, 5) }
            }
        }
        .onAppear { suggested = suggestions }
    }

    private var toggle: some View {
        Button(tr(showsAll ? "skill.next" : "skill.all")) {
            suggested = suggestions
            showsAll.toggle()
            model.feedback.play(.tap)
        }
        .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
        .accessibilityIdentifier("all-skills")
    }

    private var level: some View {
        let cook = model.progress.cook
        return HStack(spacing: 12) {
            Text(tr("cook.level", cook.level, cook.title)).rounded(.headline, .black).lineLimit(1).minimumScaleFactor(0.6)
            if room.width > 620 { Bar(share: cook.towardsNext).frame(minWidth: 50) } else { Spacer(minLength: 0) }
            Chip(
                icon: "sparkles", text: tr("skill.points", cook.pointsLeft),
                color: cook.pointsLeft > 0 ? Color(UIColor(hex: 0xFFE27A)) : .cream
            )
            .fixedSize()
            .accessibilityIdentifier("points")
            if !room.isNarrow { toggle.fixedSize().padding(.bottom, 5) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .card()
    }

    // MARK: What to learn next

    /// One of each kind: the one that is known the least.
    private var suggestions: [Skill] {
        let cook = model.progress.cook
        return SkillBranch.allCases.compactMap { branch in
            Skill.allCases.filter { $0.branch == branch && cook.rank($0) < Skill.mostRanks }.min { cook.rank($0) < cook.rank($1) }
        }
    }

    private var cards: some View {
        Sides(alignment: .top, spacing: 12) {
            ForEach(suggested, id: \.self) { card($0) }
        }
        .frame(maxHeight: room.isNarrow ? nil : 270)
        .scrolls(room.isShort)
    }

    private func card(_ skill: Skill) -> some View {
        VStack(spacing: 6) {
            Image(systemName: skill.icon).font(.system(size: 30, weight: .heavy)).foregroundStyle(Color.chili).frame(height: 36)
                .accessibilityHidden(true)
            Text(tr("skill.\(skill.rawValue).name")).rounded(.headline, .black).lineLimit(1).minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Text(tr("skill.\(skill.rawValue).about")).rounded(.subheadline).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            dots(skill)
            train(skill, id: "train-\(skill.rawValue)")
        }
        .padding(12)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
    }

    private func dots(_ skill: Skill) -> some View {
        let rank = model.progress.cook.rank(skill)
        return HStack(spacing: 4) {
            ForEach(0..<Skill.mostRanks, id: \.self) { i in
                Circle().fill(i < rank ? Color.chili : Color.ink.opacity(0.15))
                    .overlay(Circle().strokeBorder(Color.ink, lineWidth: 1.5)).frame(width: 13, height: 13)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(tr("skill.rank", rank, Skill.mostRanks))
        .accessibilityAddTraits(.isStaticText)
    }

    private func train(_ skill: Skill, id: String) -> some View {
        let canTrain = model.progress.cook.canTrain(skill)
        return Button(tr("skill.train")) {
            var worked = false
            model.update { worked = $0.train(skill) }
            if worked { model.feedback.play(.upgrade) }
        }
        .buttonStyle(ChunkyButton())
        .disabled(!canTrain)
        .opacity(canTrain ? 1 : 0.5)
        .accessibilityLabel("\(tr("skill.train")), \(tr("skill.\(skill.rawValue).name"))")
        .accessibilityIdentifier(id)
    }

    // MARK: All of them

    private var tree: some View {
        Sides(alignment: .top, spacing: 10) {
            VStack(spacing: 6) {
                ForEach(SkillBranch.allCases, id: \.self) { branch($0) }
            }
            .padding(8)
            .scrolls(room.isShort)
            .card()
            detail.frame(maxWidth: room.isNarrow ? .infinity : 270)
        }
    }

    private func branch(_ branch: SkillBranch) -> some View {
        let skills = Skill.allCases.filter { $0.branch == branch }
        return Group {
            if room.isNarrow {
                HStack(spacing: 6) { ForEach(skills.prefix(3), id: \.self) { tile($0) } }
                HStack(spacing: 6) { ForEach(skills.dropFirst(3), id: \.self) { tile($0) } }
            } else {
                HStack(spacing: 6) { ForEach(skills, id: \.self) { tile($0) } }
            }
        }
    }

    private func tile(_ skill: Skill) -> some View {
        Button {
            chosen = skill
            model.feedback.play(.tap)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: skill.icon).font(.system(size: 18, weight: .heavy)).foregroundStyle(Color.chili)
                dots(skill)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(chosen == skill ? Color(UIColor(hex: 0xFFE27A)) : Color.white.opacity(0.55), in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2))
        }
        .foregroundStyle(Color.ink)
        .accessibilityLabel(
            "\(tr("skill.\(skill.rawValue).name")), \(tr("skill.rank", model.progress.cook.rank(skill), Skill.mostRanks))")
        .accessibilityAddTraits(chosen == skill ? .isSelected : [])
        .accessibilityIdentifier("skill-\(skill.rawValue)")
    }

    private var detail: some View {
        let cook = model.progress.cook
        return VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(tr("skill.\(chosen.rawValue).name")).rounded(.headline, .black).foregroundStyle(Color.chili)
                Text(tr("skill.\(chosen.rawValue).about")).rounded(.subheadline).lineLimit(3, reservesSpace: !room.isNarrow).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 10) {
                if cook.pointsLeft < cook.level - 1 {
                    Button(tr("skill.forget")) {
                        model.update { $0.forgetSkills() }
                        model.feedback.play(.boing)
                    }
                    .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
                    .accessibilityIdentifier("forget")
                }
                train(chosen, id: "train")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .padding(.bottom, 4)
        .card()
    }
}

extension Skill {
    fileprivate var icon: String {
        switch self {
        case .quick: "bolt.fill"
        case .steady: "scope"
        case .strong: "hammer.fill"
        case .nimble: "arrow.up.circle.fill"
        case .spare: "plus.circle.fill"
        case .focus: "metronome.fill"
        case .patience: "leaf.fill"
        case .stagger: "tornado"
        case .trickster: "hand.raised.fill"
        case .glimpse: "eye.fill"
        case .flavour: "star.fill"
        case .saver: "tag.fill"
        case .scholar: "book.fill"
        case .luck: "sparkles"
        case .charm: "heart.fill"
        }
    }
}
