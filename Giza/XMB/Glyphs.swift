import SwiftUI

enum GlyphKind {
    case play, pause, next, previous, queue, signal, heart, download, lyrics, plus
}

struct GlyphShape: Shape {
    let kind: GlyphKind

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()

        switch kind {
        case .play:
            path.move(to: CGPoint(x: w * 0.24, y: h * 0.10))
            path.addLine(to: CGPoint(x: w * 0.88, y: h * 0.50))
            path.addLine(to: CGPoint(x: w * 0.24, y: h * 0.90))
            path.closeSubpath()

        case .pause:
            let bar = CGSize(width: w * 0.06, height: w * 0.06)
            path.addRoundedRect(in: CGRect(x: w * 0.20, y: h * 0.12, width: w * 0.22, height: h * 0.76),
                                cornerSize: bar)
            path.addRoundedRect(in: CGRect(x: w * 0.58, y: h * 0.12, width: w * 0.22, height: h * 0.76),
                                cornerSize: bar)

        case .next:
            path.move(to: CGPoint(x: w * 0.10, y: h * 0.14))
            path.addLine(to: CGPoint(x: w * 0.48, y: h * 0.50))
            path.addLine(to: CGPoint(x: w * 0.10, y: h * 0.86))
            path.closeSubpath()
            path.move(to: CGPoint(x: w * 0.52, y: h * 0.14))
            path.addLine(to: CGPoint(x: w * 0.90, y: h * 0.50))
            path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.86))
            path.closeSubpath()

        case .previous:
            path.move(to: CGPoint(x: w * 0.90, y: h * 0.14))
            path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.50))
            path.addLine(to: CGPoint(x: w * 0.90, y: h * 0.86))
            path.closeSubpath()
            path.move(to: CGPoint(x: w * 0.48, y: h * 0.14))
            path.addLine(to: CGPoint(x: w * 0.10, y: h * 0.50))
            path.addLine(to: CGPoint(x: w * 0.48, y: h * 0.86))
            path.closeSubpath()

        case .queue:
            let bar = CGSize(width: w * 0.04, height: w * 0.04)
            for row in 0..<3 {
                let y = h * (0.24 + Double(row) * 0.24)
                path.addRoundedRect(in: CGRect(x: w * 0.12, y: y, width: w * 0.76, height: h * 0.10),
                                    cornerSize: bar)
            }

        case .signal:
            let bar = CGSize(width: w * 0.05, height: w * 0.05)
            let heights: [Double] = [0.34, 0.58, 0.84, 0.58, 0.34]
            for (index, factor) in heights.enumerated() {
                let x = w * (0.10 + Double(index) * 0.17)
                let barHeight = h * factor
                path.addRoundedRect(in: CGRect(x: x, y: (h - barHeight) / 2, width: w * 0.11, height: barHeight),
                                    cornerSize: bar)
            }

        case .download:
            let corner = CGSize(width: w * 0.03, height: w * 0.03)
            path.addRoundedRect(in: CGRect(x: w * 0.44, y: h * 0.08, width: w * 0.12, height: h * 0.46),
                                cornerSize: corner)
            path.move(to: CGPoint(x: w * 0.28, y: h * 0.48))
            path.addLine(to: CGPoint(x: w * 0.72, y: h * 0.48))
            path.addLine(to: CGPoint(x: w * 0.50, y: h * 0.74))
            path.closeSubpath()
            path.addRoundedRect(in: CGRect(x: w * 0.20, y: h * 0.82, width: w * 0.60, height: h * 0.09),
                                cornerSize: corner)

        case .lyrics:
            let corner = CGSize(width: w * 0.03, height: w * 0.03)
            let widths: [Double] = [0.72, 0.52, 0.62, 0.40]
            for (index, factor) in widths.enumerated() {
                let y = h * (0.18 + Double(index) * 0.18)
                path.addRoundedRect(in: CGRect(x: w * 0.14, y: y, width: w * factor, height: h * 0.09),
                                    cornerSize: corner)
            }

        case .plus:
            let corner = CGSize(width: w * 0.03, height: w * 0.03)
            path.addRoundedRect(in: CGRect(x: w * 0.44, y: h * 0.16, width: w * 0.12, height: h * 0.68),
                                cornerSize: corner)
            path.addRoundedRect(in: CGRect(x: w * 0.16, y: h * 0.44, width: w * 0.68, height: h * 0.12),
                                cornerSize: corner)

        case .heart:
            path.move(to: CGPoint(x: w * 0.50, y: h * 0.90))
            path.addCurve(to: CGPoint(x: w * 0.02, y: h * 0.32),
                          control1: CGPoint(x: w * 0.14, y: h * 0.76),
                          control2: CGPoint(x: w * 0.02, y: h * 0.56))
            path.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.20),
                          control1: CGPoint(x: w * 0.02, y: h * 0.04),
                          control2: CGPoint(x: w * 0.46, y: h * 0.02))
            path.addCurve(to: CGPoint(x: w * 0.98, y: h * 0.32),
                          control1: CGPoint(x: w * 0.54, y: h * 0.02),
                          control2: CGPoint(x: w * 0.98, y: h * 0.04))
            path.addCurve(to: CGPoint(x: w * 0.50, y: h * 0.90),
                          control1: CGPoint(x: w * 0.98, y: h * 0.56),
                          control2: CGPoint(x: w * 0.86, y: h * 0.76))
            path.closeSubpath()
        }

        return path
    }
}

/// Solid white control glyph with a soft shadow.
struct ControlGlyph: View {
    let kind: GlyphKind
    var size: CGFloat = 16

    var body: some View {
        GlyphShape(kind: kind)
            .fill(
                LinearGradient(
                    colors: [Color.white, Color(white: 0.90), Color(white: 0.72)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                GlyphShape(kind: kind)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.85), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
            )
            .overlay(
                GlyphShape(kind: kind)
                    .stroke(Color.white.opacity(0.40), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(0.5), radius: 1.6, y: 1)
            .frame(width: size, height: size)
    }
}
