import Foundation
import SwiftUI

struct XMBLayout {
    let size: CGSize

    var isLandscape: Bool { size.width > size.height }

    var iconSize: CGFloat { isLandscape ? 32 : 30 }
    var iconSpacing: CGFloat { isLandscape ? 34 : 28 }
    var iconRowY: CGFloat { size.height * (isLandscape ? 0.30 : 0.36) }
    var listTop: CGFloat { iconRowY + (isLandscape ? 44 : 40) }
    var rowHeight: CGFloat { isLandscape ? 42 : 46 }
    var tile: CGFloat { 30 }
    var margin: CGFloat { isLandscape ? 30 : 20 }

    var iconRowWidth: CGFloat {
        let count = CGFloat(ColumnID.allCases.count)
        return count * iconSize + (count - 1) * iconSpacing
    }

    func iconCenterX(_ index: Int) -> CGFloat {
        let first = (size.width - iconRowWidth) / 2 + iconSize / 2
        return first + CGFloat(index) * (iconSize + iconSpacing)
    }

    /// The vertical column sits under the selected icon, clamped so labels never
    /// run off the right edge on a phone-width screen.
    func listAnchor(_ index: Int) -> CGFloat {
        min(iconCenterX(index), size.width * (isLandscape ? 0.42 : 0.34))
    }
}

enum Palette {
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
