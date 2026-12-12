import Foundation
import SwiftUI

/// The PS3 wave: a tinted field, a bright horizon, flat silk ribbons below it and
/// a few drifting sparkles. Everything is one Canvas at 30 fps.
struct WaveView: View {
    var tint: Double = Palette.accentHue
    var paused: Bool = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused || scenePhase != .active)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                draw(into: &ctx, size: size, time: time, hue: Wave.hue(at: time, tint: tint))
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
    }

    private func draw(into ctx: inout GraphicsContext, size: CGSize, time: TimeInterval, hue: Double) {
        let width = Double(size.width)
        let height = Double(size.height)
        let horizon = height * 0.56

        // Backdrop: lit at the top, sinking to black.
        let field = Path(CGRect(origin: .zero, size: size))
        ctx.fill(field, with: .linearGradient(
            Gradient(colors: [
                Color(hue: hue, saturation: 0.52, brightness: 0.26),
                Color(hue: hue, saturation: 0.60, brightness: 0.10),
                Color.black,
            ]),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: height)
        ))

        ctx.blendMode = .plusLighter

        // Soft light above the horizon.
        let glow = Path(CGRect(x: 0, y: horizon - height * 0.10, width: width, height: height * 0.16))
        ctx.fill(glow, with: .linearGradient(
            Gradient(colors: [
                .clear,
                Color(hue: hue, saturation: 0.35, brightness: 1).opacity(0.10),
                .clear,
            ]),
            startPoint: CGPoint(x: 0, y: horizon - height * 0.10),
            endPoint: CGPoint(x: 0, y: horizon + height * 0.06)
        ))

        // The horizon line.
        var line = Path()
        let steps = 90
        for step in 0...steps {
            let x = width * Double(step) / Double(steps)
            let arc = sin(Double.pi * x / width)
            let y = horizon - height * 0.018 * arc + height * 0.004 * sin(time * 0.25 + x / width * 5)
            if step == 0 {
                line.move(to: CGPoint(x: x, y: y))
            } else {
                line.addLine(to: CGPoint(x: x, y: y))
            }
        }
        let fade = Gradient(colors: [
            .white.opacity(0.0),
            .white.opacity(0.55),
            .white.opacity(0.55),
            .white.opacity(0.0),
        ])
        ctx.stroke(line, with: .linearGradient(fade, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                   lineWidth: 1.4)
        ctx.opacity = 0.12
        ctx.stroke(line, with: .linearGradient(fade, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                   lineWidth: 7)
        ctx.opacity = 1

        // Ribbons below the horizon.
        let colour = Color(hue: hue, saturation: 0.6, brightness: 1)
        for band in 0..<4 {
            let f = Double(band) / 3.0
            let base = horizon + height * (0.05 + 0.11 * f) + height * 0.008 * sin(time * 0.12 + f * 4)
            let amp = height * (0.018 - 0.008 * f) * (1 + 0.2 * sin(time * 0.07 + f))
            let thickness = height * (0.026 - 0.006 * f)
            let phase = time * (0.10 + 0.03 * f) + f * 2.4
            let k = 2 * Double.pi / (width * (1.0 + 0.25 * f))

            var top: [CGPoint] = []
            var bottom: [CGPoint] = []
            for step in 0...64 {
                let x = width * Double(step) / 64
                let y = base + amp * sin(k * x + phase) + amp * 0.4 * sin(k * 2.7 * x - phase)
                let under = y + thickness * (1 + 0.35 * sin(k * 1.6 * x + phase * 1.2))
                top.append(CGPoint(x: x, y: y))
                bottom.append(CGPoint(x: x, y: under))
            }

            var ribbon = Path()
            if let first = top.first { ribbon.move(to: first) }
            for point in top.dropFirst() { ribbon.addLine(to: point) }
            for point in bottom.reversed() { ribbon.addLine(to: point) }
            ribbon.closeSubpath()

            ctx.fill(ribbon, with: .linearGradient(
                Gradient(colors: [colour.opacity(0.055), colour.opacity(0.008)]),
                startPoint: CGPoint(x: 0, y: base),
                endPoint: CGPoint(x: 0, y: base + thickness * 2)
            ))
        }

        // Sparkles.
        for index in 0..<16 {
            let seedX = frac(sin(Double(index) * 127.1) * 43758.5453)
            let seedY = frac(sin(Double(index) * 311.7) * 12543.2107)
            let x = seedX * width + 10 * sin(time * 0.18 + Double(index))
            let y = (0.60 + seedY * 0.36) * height + 5 * sin(time * 0.24 + Double(index) * 1.7)
            let twinkle = 0.5 + 0.5 * sin(time * 0.9 + Double(index) * 2.3)
            let radius = 0.5 + 0.9 * frac(sin(Double(index) * 91.7) * 8128.3)
            let alpha = 0.06 + 0.20 * twinkle
            ctx.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius,
                                            width: radius * 2, height: radius * 2)),
                     with: .color(.white.opacity(alpha)))
        }
    }

    private func frac(_ value: Double) -> Double {
        value - floor(value)
    }
}
