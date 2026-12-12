import Foundation
import SwiftUI

/// The PS3 wave: a tinted field, a drifting horizon, flowing silk ribbons and
/// sparkles. Tint eases to a new colour when the playing cover changes.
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
            Canvas { ctx, size in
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
        let horizon = height * 0.56 + height * 0.008 * sin(time * 0.55)
        let breathe = 0.92 + 0.08 * sin(time * 0.23)

        let field = Path(CGRect(origin: .zero, size: size))
        ctx.fill(field, with: .linearGradient(
            Gradient(colors: [
                Color(hue: hue, saturation: 0.55, brightness: 0.28 * breathe),
                Color(hue: hue, saturation: 0.62, brightness: 0.11 * breathe),
                Color.black,
            ]),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: height)
        ))

        ctx.blendMode = .plusLighter

        let glow = Path(CGRect(x: 0, y: horizon - height * 0.10, width: width, height: height * 0.18))
        ctx.fill(glow, with: .linearGradient(
            Gradient(colors: [
                .clear,
                Color(hue: hue, saturation: 0.38, brightness: 1).opacity(0.12),
                .clear,
            ]),
            startPoint: CGPoint(x: 0, y: horizon - height * 0.10),
            endPoint: CGPoint(x: 0, y: horizon + height * 0.08)
        ))

        var line = Path()
        let steps = 96
        for step in 0...steps {
            let x = width * Double(step) / Double(steps)
            let arc = sin(Double.pi * x / width)
            let y = horizon - height * 0.018 * arc
                + height * 0.006 * sin(time * 0.7 + x / width * 6)
            if step == 0 {
                line.move(to: CGPoint(x: x, y: y))
            } else {
                line.addLine(to: CGPoint(x: x, y: y))
            }
        }

        let fade = Gradient(colors: [
            .white.opacity(0.0),
            .white.opacity(0.60),
            .white.opacity(0.60),
            .white.opacity(0.0),
        ])
        let along = Gradient(stops: [
            .init(color: .white.opacity(0.0), location: 0.0),
            .init(color: .white.opacity(0.65), location: 0.45 + 0.05 * sin(time * 0.4)),
            .init(color: .white.opacity(0.65), location: 0.55 + 0.05 * sin(time * 0.4)),
            .init(color: .white.opacity(0.0), location: 1.0),
        ])

        ctx.stroke(line, with: .linearGradient(fade, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                   lineWidth: 1.3)
        ctx.opacity = 0.12
        ctx.stroke(line, with: .linearGradient(fade, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                   lineWidth: 8)
        ctx.opacity = 1

        let colour = Color(hue: hue, saturation: 0.62, brightness: 1)
        for band in 0..<4 {
            let f = Double(band) / 3.0
            let base = horizon + height * (0.045 + 0.115 * f)
                + height * 0.012 * sin(time * 0.32 + f * 4)
            let amp = height * (0.030 + 0.008 * f) * (1 + 0.25 * sin(time * 0.24 + f))
            let thickness = height * (0.030 - 0.006 * f) * (1 + 0.25 * sin(time * 0.55 + f * 2))
            let phase = time * (0.36 + 0.07 * f) + f * 2.4
            let k = 2 * Double.pi / (width * (0.72 + 0.16 * f))

            var top: [CGPoint] = []
            var bottom: [CGPoint] = []
            top.reserveCapacity(65)
            bottom.reserveCapacity(65)

            for step in 0...64 {
                let x = width * Double(step) / 64
                let y = base
                    + amp * sin(k * x + phase)
                    + amp * 0.45 * sin(k * 2.6 * x - phase * 1.2)
                let under = y + thickness * (1 + 0.4 * sin(k * 1.7 * x + phase * 1.4))
                top.append(CGPoint(x: x, y: y))
                bottom.append(CGPoint(x: x, y: under))
            }

            var ribbon = Path()
            if let first = top.first { ribbon.move(to: first) }
            for point in top.dropFirst() { ribbon.addLine(to: point) }
            for point in bottom.reversed() { ribbon.addLine(to: point) }
            ribbon.closeSubpath()

            ctx.fill(ribbon, with: .linearGradient(
                Gradient(colors: [colour.opacity(0.065), colour.opacity(0.010)]),
                startPoint: CGPoint(x: 0, y: base),
                endPoint: CGPoint(x: 0, y: base + thickness * 2)
            ))

            // A thin crest that travels along the ribbon.
            var crest = Path()
            if let first = top.first { crest.move(to: first) }
            for point in top.dropFirst() { crest.addLine(to: point) }
            ctx.stroke(crest, with: .linearGradient(along, startPoint: .zero, endPoint: CGPoint(x: width, y: 0)),
                       lineWidth: 0.9)
        }

        for index in 0..<18 {
            let seedX = frac(sin(Double(index) * 127.1) * 43758.5453)
            let seedY = frac(sin(Double(index) * 311.7) * 12543.2107)
            let x = seedX * width + 18 * sin(time * 0.35 + Double(index))
            let y = (0.58 + seedY * 0.38) * height + 9 * sin(time * 0.5 + Double(index) * 1.7)
            let twinkle = 0.5 + 0.5 * sin(time * 1.7 + Double(index) * 2.3)
            let radius = 0.5 + 0.9 * frac(sin(Double(index) * 91.7) * 8128.3)
            let alpha = 0.07 + 0.24 * twinkle
            ctx.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius,
                                            width: radius * 2, height: radius * 2)),
                     with: .color(.white.opacity(alpha)))
        }
    }

    private func frac(_ value: Double) -> Double {
        value - floor(value)
    }
}
