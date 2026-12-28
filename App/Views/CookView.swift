import GameCore
import SwiftUI

/// The cook: level, XP and the skill tree.
struct CookView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.room) private var room
    @State private var chosen = Skill.quick

    var body: some View {
        Page(title: tr("cook.page"), setting: .restaurant) {
            VStack(spacing: 8) {
                level
                VStack(spacing: 6) {
                    ForEach(SkillBranch.allCases, id: \.self) { branch($0) }
                }
                .padding(8)
                .scrolls(room.isShort)
                .card()
                detail
            }
        }
    }

    private var level: some View {
        let cook = model.progress.cook
        return Sides(spacing: room.isNarrow ? 6 : 12) {
            Text(tr("cook.level", cook.level, cook.title)).rounded(.headline, .black).lineLimit(1)
                .minimumScaleFactor(0.5)
                .layoutPriority(1)
            Bar(share: cook.towardsNext).frame(minWidth: 50)
            Text(cook.level < Cook.mostLevel ? "\(cook.xp.grouped)/\(Cook.xp(for: cook.level + 1).grouped) XP" : "\(cook.xp.grouped) XP")
                .rounded(.footnote, .heavy).monospacedDigit().lineLimit(1).fixedSize()
            Chip(
                icon: "sparkles", text: tr("skill.points", cook.pointsLeft),
                color: cook.pointsLeft > 0 ? Color(UIColor(hex: 0xFFE27A)) : .cream
            )
            .fixedSize()
            .accessibilityIdentifier("points")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .card()
    }

    private func branch(_ branch: SkillBranch) -> some View {
        let skills = Skill.allCases.filter { $0.branch == branch }
        return Sides(spacing: 6) {
            Text(tr("branch.\(branch.rawValue)")).rounded(.subheadline, .black).lineLimit(1).minimumScaleFactor(0.7)
                // Only a lack of width may shrink it.
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: room.isNarrow ? nil : 76, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            if room.isNarrow {
                HStack(spacing: 6) { ForEach(skills.prefix(3), id: \.self) { tile($0) } }
                HStack(spacing: 6) { ForEach(skills.dropFirst(3), id: \.self) { tile($0) } }
            } else {
                ForEach(skills, id: \.self) { tile($0) }
            }
        }
    }

    private func tile(_ skill: Skill) -> some View {
        let rank = model.progress.cook.rank(skill)
        return Button {
            chosen = skill
            model.feedback.play(.tap)
        } label: {
            VStack(spacing: 3) {
                Text(tr("skill.\(skill.rawValue).name")).rounded(.footnote, .heavy).lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 3) {
                    ForEach(0..<Skill.mostRanks, id: \.self) { i in
                        Circle().fill(i < rank ? Color.chili : Color.ink.opacity(0.15))
                            .overlay(Circle().strokeBorder(Color.ink, lineWidth: 1.5)).frame(width: 12, height: 12)
                    }
                }
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: room.height > 560 ? 64 : 46)
            .background(chosen == skill ? Color(UIColor(hex: 0xFFE27A)) : Color.white.opacity(0.55), in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink, lineWidth: 2))
        }
        .accessibilityLabel("\(tr("skill.\(skill.rawValue).name")), \(tr("skill.rank", rank, Skill.mostRanks))")
        .accessibilityAddTraits(chosen == skill ? .isSelected : [])
        .accessibilityIdentifier("skill-\(skill.rawValue)")
    }

    private var detail: some View {
        let cook = model.progress.cook
        return Sides(spacing: 10) {
            Text(tr("skill.\(chosen.rawValue).about")).rounded(.subheadline, .heavy).lineLimit(2).minimumScaleFactor(0.7)
            if !room.isNarrow { Spacer(minLength: 0) }
            if cook.pointsLeft < cook.level - 1 {
                Button(tr("skill.forget")) {
                    model.update { $0.forgetSkills() }
                    model.feedback.play(.boing)
                }
                .buttonStyle(ChunkyButton(color: .cream, ink: .ink, slim: true))
                .accessibilityIdentifier("forget")
            }
            Button(tr("skill.train")) {
                var worked = false
                model.update { worked = $0.train(chosen) }
                if worked { model.feedback.play(.upgrade) }
            }
            .buttonStyle(ChunkyButton(slim: true))
            .disabled(!cook.canTrain(chosen))
            .opacity(cook.canTrain(chosen) ? 1 : 0.5)
            .accessibilityIdentifier("train")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .card()
    }
}
