import GameCore
import SwiftUI

/// The space a screen has inside its window, without the safe areas and the
/// fold. Every screen asks this and never the kind of device.
struct Room: Equatable {
    var width = 800.0
    var height = 400.0
    /// The screen is folded a little, so half of it is out of use.
    var isFolded = false

    /// Too narrow for two columns. In a low window, such as a closed iPhone Duo,
    /// one column would be cut off below, so there two may be tighter.
    var isNarrow: Bool { width < (height < 500 ? 540 : 600) }
    /// A page made for a phone does not fit, and has to scroll.
    var isShort: Bool { isNarrow || height < 335 }
    var isTall: Bool { Bench.isTall(Vec(width, height)) }
    /// Room for more than a phone shows.
    var isWide: Bool { width > 1000 }
}

extension EnvironmentValues {
    @Entry var room = Room()
}

/// Side by side, or one above the other in a narrow window.
struct Sides<Content: View>: View {
    @Environment(\.room) private var room
    var alignment = VerticalAlignment.center
    var spacing = 12.0
    @ViewBuilder var content: Content

    var body: some View {
        let layout =
            room.isNarrow
            ? AnyLayout(VStackLayout(spacing: spacing)) : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}

extension View {
    /// Lets a page scroll in a narrow window, where it is longer than the screen.
    @ViewBuilder func scrolls(_ isNeeded: Bool) -> some View {
        if isNeeded { ScrollView { self }.scrollBounceBehavior(.basedOnSize) } else { self }
    }
}

/// Measures the window, and moves everything to one side of a fold.
struct Fitted<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { space in
            let pad = fold(in: space)
            content
                .safeAreaPadding(EdgeInsets(pad ?? Edges()))
                .environment(\.room, room(space.size, pad))
        }
    }

    private func room(_ size: CGSize, _ pad: Edges?) -> Room {
        guard let pad else { return Room(width: size.width, height: size.height) }
        return Room(width: size.width - pad.left - pad.right, height: size.height - pad.top - pad.bottom, isFolded: true)
    }

    /// What to keep free, or nil on a flat screen.
    private func fold(in space: GeometryProxy) -> Edges? {
        var fold: CGRect?
        if #available(iOS 27.1, *) {
            fold = space.reservedRegions(kind: .division).first { $0.isActive }?.frame
        }
        #if DEBUG
            if let demo = LaunchOptions.current.fold {
                let half = CGPoint(x: space.size.width / 2, y: space.size.height / 2)
                fold =
                    demo == "across"
                    ? CGRect(x: 0, y: half.y - 12, width: space.size.width, height: 24)
                    : CGRect(x: half.x - 12, y: 0, width: 24, height: space.size.height)
            }
        #endif
        return fold.map {
            Fold.clear(size: Vec(space.size.width, space.size.height), x: $0.minX, y: $0.minY, width: $0.width, height: $0.height)
        }
    }
}

extension GeometryProxy {
    /// The whole window with what the device takes, and what that is.
    var window: (size: Vec, edges: Edges) {
        let insets = safeAreaInsets
        return (
            Vec(size.width + insets.leading + insets.trailing, size.height + insets.top + insets.bottom),
            Edges(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
        )
    }
}

extension EdgeInsets {
    init(_ edges: Edges) {
        self.init(top: edges.top, leading: edges.left, bottom: edges.bottom, trailing: edges.right)
    }
}
