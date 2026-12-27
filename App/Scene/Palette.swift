import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

enum Palette {
    static let ink = UIColor(hex: 0x43261A)
    static let cream = UIColor(hex: 0xFFF6E0)
    static let chili = UIColor(hex: 0xE4412B)
    static let lime = UIColor(hex: 0x8CBF3F)
    static let tile = UIColor(hex: 0x1F7A78)
    static let tileLine = UIColor(hex: 0x2C8F8B)
    static let wood = UIColor(hex: 0xECC07E)
    static let woodDark = UIColor(hex: 0xD79E57)
    static let woodEdge = UIColor(hex: 0x9C6532)
}

extension Color {
    static let ink = Color(Palette.ink)
    static let cream = Color(Palette.cream)
    static let chili = Color(Palette.chili)
    static let lime = Color(Palette.lime)
}
