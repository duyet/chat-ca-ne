import GameCore
import SwiftUI

/// The fish book: who was caught, how it dodges and how to catch it.
struct BookView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var kind = FishKind.ro

    var body: some View {
        Page(title: "Sổ cá", setting: .river) {
            HStack(spacing: 14) {
                VStack(spacing: 6) {
                    ForEach(FishKind.allCases, id: \.self) { tab($0) }
                }
                .frame(width: 112)
                page
            }
        }
    }

    private func tab(_ tab: FishKind) -> some View {
        let isCaught = model.progress.hasCaught(tab)
        return Button {
            kind = tab
            model.feedback.play(.tap)
        } label: {
            picture(tab)
                .padding(6)
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 74)
                .background(kind == tab ? Color.cream : Color.cream.opacity(0.65), in: .rect(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(kind == tab ? Color.chili : Color.ink, lineWidth: kind == tab ? 4 : 2.5))
        }
        .accessibilityLabel(isCaught ? tab.name : "Cá chưa bắt được")
        .accessibilityAddTraits(kind == tab ? .isSelected : [])
        .accessibilityIdentifier("fish-\(tab.rawValue)")
    }

    /// A dark shape until it is caught.
    private func picture(_ kind: FishKind) -> some View {
        Image("\(kind.rawValue)-whole")
            .resizable()
            .renderingMode(model.progress.hasCaught(kind) ? .original : .template)
            .scaledToFit()
            .foregroundStyle(Color.ink.opacity(0.7))
    }

    private var page: some View {
        let isCaught = model.progress.hasCaught(kind)
        let levels = Level.all.filter { $0.fish.contains { $0.kind == kind } }.map { "\($0.id)" }
        return HStack(spacing: 16) {
            picture(kind)
                .frame(maxWidth: 230)
                .id(kind)
                .transition(calm ? .opacity : .scale(scale: 0.7).combined(with: .opacity))
            VStack(alignment: .leading, spacing: 7) {
                Text(isCaught ? kind.name : "???").rounded(.title, .black).accessibilityAddTraits(.isHeader)
                if isCaught {
                    Text(kind.character).rounded(.subheadline)
                    fact("Chiêu né", kind.dodge)
                    fact("Mẹo", kind.tip)
                } else {
                    Text("Chặt trúng nó một lần để biết nó né kiểu gì.").rounded(.subheadline)
                }
                Text("Gặp ở màn \(levels.joined(separator: ", "))").rounded(.footnote).opacity(0.75)
            }
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
        .animation(.spring(duration: 0.3, bounce: calm ? 0 : 0.4), value: kind)
    }

    private func fact(_ name: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).rounded(.footnote, .black).foregroundStyle(Color.chili)
            Text(text).rounded(.subheadline, .heavy).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

extension FishKind {
    var name: String {
        switch self {
        case .ro: "Cá rô"
        case .loc: "Cá lóc"
        case .tre: "Cá trê"
        case .chep: "Cá chép"
        case .ho: "Trùm cá hô"
        }
    }

    var character: String {
        switch self {
        case .ro: "Nhỏ mà lanh, không chịu đứng yên."
        case .loc: "Lì đòn số một, dán băng cá nhân vẫn cười."
        case .tre: "Tỉnh bơ, nhảy ra rồi lại nhảy về."
        case .chep: "Điệu đà, thích bật cao cho mọi người ngắm."
        case .ho: "To nhất chợ, đội nón lá, chiêu nào cũng biết."
        }
    }

    var dodge: String {
        switch self {
        case .ro: "Nhảy phắt ra xa lưỡi dao."
        case .loc: "Trượt một đường dài theo hướng đầu."
        case .tre: "Nhảy ra, rồi nhảy về chỗ cũ."
        case .chep: "Bật thẳng lên, rơi đúng chỗ cũ."
        case .ho: "Đổi qua lại cả bốn chiêu, trúng đòn thì nhanh hơn."
        }
    }

    var tip: String {
        switch self {
        case .ro: "Sát mép thớt, nó sẽ nhảy ngược qua dao."
        case .loc: "Đầu cá chỉ đâu, đưa dao tới đó chờ sẵn."
        case .tre: "Đừng đuổi theo. Giữ dao ở chỗ cũ."
        case .chep: "Đừng vội. Đợi nó đáp xuống rồi mới chặt."
        case .ho: "Nhìn mắt và thân để đoán chiêu tiếp theo."
        }
    }
}
