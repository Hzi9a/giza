import Foundation
import SwiftUI

enum Metrics {
    static let iconRowY: CGFloat = 0.38
    static let icon: CGFloat = 52
    static let iconSelected: CGFloat = 64
    static let iconRowSpacing: CGFloat = 18
    static let rowHeight: CGFloat = 46
    static let margin: CGFloat = 20
    static let maxVisibleRows = 6
}

enum Palette {
    static let bgTop = Color(red: 0.02, green: 0.05, blue: 0.11)
    static let bgBottom = Color(red: 0.01, green: 0.01, blue: 0.03)
    static let ink = Color.white
    static let dim = Color.white.opacity(0.55)
    static let accentHue: Double = 0.58
}

enum Wave {
    /// PS3's wave drifts through blue, teal and violet over a slow cycle.
    static func hue(at time: TimeInterval, tint: Double = Palette.accentHue) -> Double {
        let drift = 0.055 * sin(time / 83.0) + 0.02 * sin(time / 31.0 + 1.3)
        return (tint + drift).truncatingRemainder(dividingBy: 1)
    }
}
