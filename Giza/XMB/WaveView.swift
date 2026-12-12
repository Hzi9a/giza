import Foundation
import SwiftUI

struct WaveView: View {
    var tint: Double = Palette.accentHue
    var paused: Bool = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.bgTop, Palette.bgBottom],
                           startPoint: .top, endPoint: .bottom)

            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused || scenePhase != .active)) { context in
                Canvas { ctx, size in
                    let time = context.date.timeIntervalSinceReferenceDate
                    draw(into: &ctx, size: size, time: time, hue: Wave.hue(at: time, tint: tint))
                }
            }

            RadialGradient(
                colors: [Color(hue: tint, saturation: 0.45, brightness: 0.5).opacity(0.30), .clear],
                center: UnitPoint(x: 0.5, y: 0.38),
                startRadius: 10,
                endRadius: 460
            )
        }
        .ignoresSafeArea()
    }

    /// Six translucent silk ribbons, additive, PS3-ish. Cheap enough for an A11 at 30 fps.
    private func draw(into ctx: inout GraphicsContext, size: CGSize, time: TimeInterval, hue: Double) {
        let width = size.width
        let height = size.height
        ctx.blendMode = .plusLighter

        for band in 0..<7 {
            let f = Double(band) / 6.0
            let base = height * (0.08 + 0.13 * f) + height * 0.015 * sin(time * 0.09 + f * 5.0)
            let amp = height * (0.024 + 0.016 * f) * (1.0 + 0.15 * sin(time * 0.05 + f))
            let thickness = height * (0.012 + 0.010 * (1.0 - f)) * (1.0 + 0.25 * sin(time * 0.17 + f * 2.0))
            let phase = time * (0.18 + 0.04 * f) + f * 2.2
            let k1 = 2.0 * Double.pi / (Double(width) * (0.85 + 0.2 * f))
            let k2 = k1 * 2.4

            let steps = 64
            var top: [CGPoint] = []
            var bottom: [CGPoint] = []
            top.reserveCapacity(steps + 1)
            bottom.reserveCapacity(steps + 1)

            for step in 0...steps {
                let x = Double(width) * Double(step) / Double(steps)
                let y = base + amp * sin(k1 * x + phase) + amp * 0.45 * sin(k2 * x - phase * 0.7 + f * 1.5)
                let under = y + thickness * (1.0 + 0.45 * sin(k1 * 1.6 * x + phase * 1.3))
                top.append(CGPoint(x: x, y: y))
                bottom.append(CGPoint(x: x, y: under))
            }

            var path = Path()
            if let first = top.first { path.move(to: first) }
            for point in top.dropFirst() { path.addLine(to: point) }
            for point in bottom.reversed() { path.addLine(to: point) }
            path.closeSubpath()

            let color = Color(hue: hue, saturation: 0.55, brightness: 1.0)
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [color.opacity(0.10), color.opacity(0.02)]),
                startPoint: CGPoint(x: 0, y: base),
                endPoint: CGPoint(x: 0, y: base + thickness * 2.5)
            )
            ctx.fill(path, with: shading)

            if band % 2 == 0 {
                var edge = Path()
                if let first = top.first { edge.move(to: first) }
                for point in top.dropFirst() { edge.addLine(to: point) }
                ctx.stroke(edge, with: .color(.white.opacity(0.05)), lineWidth: 1)
            }
        }
    }
}
