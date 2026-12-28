import SpriteKit

/// A picture that is not drawn yet, and where it lies around its node.
struct Drawing: Sendable {
    let area: CGRect
    let draw: @Sendable () -> UIImage

    /// Puts the middle of the node where the area has its zero.
    var anchor: CGPoint { CGPoint(x: -area.minX / area.width, y: -area.minY / area.height) }
}

/// Draws pictures away from the main thread, so that a chop never holds up a
/// frame. A picture is there a frame or two later.
enum Painter {
    /// The same when it still has to be worked out what to draw.
    static func paint(
        _ plan: @escaping @Sendable () -> Drawing, _ done: @escaping @MainActor @Sendable (SKTexture, Drawing) -> Void
    ) {
        Task.detached(priority: .userInitiated) {
            let drawing = plan()
            let image = drawing.draw()
            await MainActor.run { done(SKTexture(image: image), drawing) }
        }
    }

    static func paint(_ draw: @escaping @Sendable () -> UIImage, _ done: @escaping @MainActor @Sendable (SKTexture) -> Void) {
        Task.detached(priority: .userInitiated) {
            let image = draw()
            await MainActor.run { done(SKTexture(image: image)) }
        }
    }
}
