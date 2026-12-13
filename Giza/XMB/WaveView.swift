import Foundation
import SwiftUI

/// The PS3 wave: a tinted field, a bright horizon, and three translucent silk
/// sheets whose crests carry a travelling highlight. Tint eases to a new colour
/// when the playing cover changes.
struct WaveView: View {
    var tint: Double = Palette.accentHue
    var paused: Bool = false

    @Environment(\.scenePhase) private var scenePhase
    @State private var fromHue: Double = Palette.accentHue
    @State private var toHue: Double = Palette.accentHue
    @State private var changeTime: TimeInterval = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused || scenePhase != .active)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            Canvas(opaque: false, rendersAsynchronously: true) { ctx, size in
                draw(into: &ctx, size: size, time: time, hue: hue(at: time))
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .onAppear {
            if changeTime == 0 {
                fromHue = tint
                toHue = tint
            }
        }
        .onChange(of: tint) { value in
            fromHue = toHue
            toHue = value
            changeTime = Date().timeIntervalSinceReferenceDate
        }
    }

    /// Ease between cover colours along the shortest arc around the wheel.
    private func hue(at time: TimeInterval) -> Double {
        guard changeTime > 0 else { return Wave.hue(at: time, tint: tint) }

        let progress = min(1, max(0, (time - changeTime) / 1.5))
        let eased = progress * progress * (3 - 2 * progress)

        var delta = (toHue - fromHue).truncatingRemainder(dividingBy: 1)
        if delta > 0.5 { delta -= 1 }
        if delta < -0.5 { delta += 1 }

        var blended = (fromHue + delta * eased).truncatingRemainder(dividingBy: 1)
        if blended < 0 { blended += 1 }
        return Wave.hue(at: time, tint: blended)
    }

    private func draw(into ctx: inout GraphicsContext, size: CGSize, time: TimeInterval, hue: Double) {
        let width = Double(size.width)
        let height = Double(size.height)
        let horizon = height * 0.60 + height * 0.006 * sin(time * 0.42)

        // Night field above the horizon.
        let field = Path(CGRect(origin: .zero, size: size))
        ctx.fill(field, with: .linearGradient(
            Gradient(colors: [
                Color(hue: hue, saturation: 0.58, brightness: 0.30),
                Color(hue: hue, saturation: 0.64, brightness: 0.12),
                Color.black,
            ]),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: height)
        ))

        ctx.blendMode = .plusLighter

        // Soft glow hugging the horizon.
        let glow = Path(CGRect(x: 0, y: horizon - height * 0.12, width: width, height: height * 0.20))
        ctx.fill(glow, with: .linearGradient(
            Gradient(colors: [
                .clear,
                Color(hue: hue, saturation: 0.40, brightness: 1).opacity(0.14),
                .clear,
            ]),
            startPoint: CGPoint(x: 0, y: horizon - height * 0.12),
            endPoint: CGPoint(x: 0, y: horizon + height * 0.08)
        ))

        // Sheets, far to near.
        sheet(&ctx, width: width, height: height, horizon: horizon, time: time, hue: hue,
              offset: 0.0, amplitude: 0.030, thickness: 0.10, alpha: 0.050,
              speed: 0.30, frequency: 0.80, rise: 0.00)
        sheet(&ctx, width: width, height: height, horizon: horizon, time: time, hue: hue,
              offset: 1.1, amplitude: 0.050, thickness: 0.16, alpha: 0.075,
              speed: 0.22, frequency: 0.62, rise: 0.035)
        sheet(&ctx, width: width, height: height, horizon: horizon, time: time, hue: hue,
              offset: 2.3, amplitude: 0.075, thickness: 0.24, alpha: 0.065,
              speed: 0.15, frequency: 0.46, rise: 0.085)

        sparkles(&ctx, width: width, height: height, horizon: horizon, time: time)
    }

    /// One silk sheet: filled body, interior fold lines, and a bright crest whose
    /// highlight slides along the wave.
    private func sheet(_ ctx: inout GraphicsContext,
                       width: Double, height: Double, horizon: Double,
                       time: Double, hue: Double,
                       offset: Double, amplitude: Double, thickness: Double,
                       alpha: Double, speed: Double, frequency: Double, rise: Double) {
        let steps = 110
        let k = 2 * Double.pi * frequency / width
        let top = horizon + height * rise

        var upper: [CGPoint] = []
        var lower: [CGPoint] = []
        upper.reserveCapacity(steps + 1)
        lower.reserveCapacity(steps + 1)

        for step in 0...steps {
            let x = width * Double(step) / Double(steps)
            let wave = amplitude * height * sin(k * x + time * speed + offset)
                + amplitude * height * 0.38 * sin(k * 2.35 * x - time * speed * 1.5 + offset * 1.6)
            let y = top + wave
            let depth = thickness * height * (1 + 0.28 * sin(k * 1.7 * x + time * speed * 1.1 + offset))
            upper.append(CGPoint(x: x, y: y))
            lower.append(CGPoint(x: x, y: y + depth))
        }

        var body = Path()
        if let first = upper.first { body.move(to: first) }
        for point in upper.dropFirst() { body.addLine(to: point) }
        for point in lower.reversed() { body.addLine(to: point) }
        body.closeSubpath()

        let colour = Color(hue: hue, saturation: 0.62, brightness: 1)
        ctx.fill(body, with: .linearGradient(
            Gradient(colors: [
                colour.opacity(alpha),
                colour.opacity(alpha * 0.35),
                colour.opacity(alpha * 0.10),
            ]),
            startPoint: CGPoint(x: 0, y: top),
            endPoint: CGPoint(x: 0, y: top + thickness * height)
        ))

        // Interior folds.
        for fold in 1...2 {
            let fraction = Double(fold) / 3.0
            var line = Path()
            for (index, point) in upper.enumerated() {
                let offsetY = (lower[index].y - point.y) * fraction
                let folded = CGPoint(x: point.x, y: point.y + offsetY)
                if index == 0 { line.move(to: folded) } else { line.addLine(to: folded) }
            }
            ctx.stroke(line, with: .color(colour.opacity(alpha * 0.55)), lineWidth: 0.7)
        }

        // Crest with a highlight that travels along it.
        let shine = 0.5 + 0.38 * sin(time * 0.13 + offset)
        let crestStops = Gradient(stops: [
            .init(color: .white.opacity(0.0), location: max(0, shine - 0.30)),
            .init(color: .white.opacity(0.50), location: shine),
            .init(color: .white.opacity(0.0), location: min(1, shine + 0.30)),
        ])

        var crest = Path()
        if let first = upper.first { crest.move(to: first) }
        for point in upper.dropFirst() { crest.addLine(to: point) }

        ctx.stroke(crest,
                   with: .linearGradient(crestStops, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                   lineWidth: 1.1)
        ctx.opacity = 0.25
        ctx.stroke(crest,
                   with: .linearGradient(crestStops, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                   lineWidth: 5)
        ctx.opacity = 1
    }

    private func sparkles(_ ctx: inout GraphicsContext,
                          width: Double, height: Double, horizon: Double, time: Double) {
        for index in 0..<20 {
            let seedX = frac(sin(Double(index) * 127.1) * 43758.5453)
            let seedY = frac(sin(Double(index) * 311.7) * 12543.2107)
            let x = seedX * width + 20 * sin(time * 0.3 + Double(index))
            let y = horizon + seedY * height * 0.34 + 8 * sin(time * 0.45 + Double(index) * 1.7)
            let twinkle = 0.5 + 0.5 * sin(time * 1.5 + Double(index) * 2.3)
            let radius = 0.5 + 1.0 * frac(sin(Double(index) * 91.7) * 8128.3)
            let alpha = 0.05 + 0.22 * twinkle
            ctx.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius,
                                            width: radius * 2, height: radius * 2)),
                     with: .color(.white.opacity(alpha)))
        }
    }

    private func frac(_ value: Double) -> Double {
        value - floor(value)
    }
}
