import Foundation
import SwiftUI

struct XMBLayout {
    let size: CGSize

    var isLandscape: Bool { size.width > size.height }

    var iconSize: CGFloat { isLandscape ? 32 : 30 }
    var iconSpacing: CGFloat { isLandscape ? 34 : 28 }
    var iconRowY: CGFloat { size.height * (isLandscape ? 0.29 : 0.36) }
    var listTop: CGFloat { iconRowY + (isLandscape ? 40 : 40) }
    var rowHeight: CGFloat { isLandscape ? 40 : 46 }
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

/// The PS3 theme colour chosen in Settings. The wave falls back to it when no
/// cover is playing.
final class ThemeStore: ObservableObject {
    static let shared = ThemeStore()

    @Published var hue: Double {
        didSet { UserDefaults.standard.set(hue, forKey: "giza.hue") }
    }

    @Published var waveEnabled: Bool {
        didSet { UserDefaults.standard.set(waveEnabled, forKey: "giza.wave") }
    }

    static let presets: [(String, Double)] = [
        ("Original", 0.58),
        ("Emerald", 0.33),
        ("Violet", 0.78),
        ("Crimson", 0.99),
        ("Amber", 0.10),
        ("Teal", 0.47),
    ]

    private init() {
        hue = UserDefaults.standard.object(forKey: "giza.hue") as? Double ?? Palette.accentHue
        if UserDefaults.standard.object(forKey: "giza.wave") == nil {
            waveEnabled = true
        } else {
            waveEnabled = UserDefaults.standard.bool(forKey: "giza.wave")
        }
    }
}

/// PS3-style type: white with a subtle top-to-bottom sheen and a soft shadow.
struct PS3Ink: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: weight))
            .foregroundStyle(
                LinearGradient(
                    colors: [Color.white, Color(white: 0.78)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: .black.opacity(0.5), radius: 1.4, y: 1)
    }
}

extension View {
    func ps3Ink(_ size: CGFloat, weight: Font.Weight = .light) -> some View {
        modifier(PS3Ink(size: size, weight: weight))
    }
}
