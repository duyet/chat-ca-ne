/// One short lesson about something that is not plain to see. It comes the
/// first time it matters, while the game goes on, and never again.
public enum Guide: String, CaseIterable, Codable, Sendable {
    /// The fish lies still: cut it into even slices.
    case feast
    /// What the customer asks for earns a star.
    case order
    /// The little knife covers the head.
    case parry
}
