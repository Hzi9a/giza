import SwiftUI

/// Pseudo-spectrum in the PS3 player's spirit. It is decorative, not an FFT.
struct VisualizerView: View {
    let hue: Double
    let active: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !active)) { context in
            Canvas(opaque: false, rendersAsynchronously: true) { ctx, size in
                let time = context.date.timeIntervalSinceReferenceDate
                let bars = 56
                let gap = 2.0
                let width = Double(size.width)
                let height = Double(size.height)
                let barWidth = max(1, (width - gap * Double(bars - 1)) / Double(bars))
                let colour = Color(hue: hue, saturation: 0.55, brightness: 1)

                for index in 0..<bars {
                    let seed = frac(sin(Double(index) * 12.9898) * 43758.5453)
                    let phase = time * (1.4 + seed * 2.6) + Double(index) * 0.55
                    let energy = 0.18 + 0.82 * abs(sin(phase) * cos(phase * 0.63 + seed * 6.1))
                    let barHeight = height * energy
                    let rect = CGRect(
                        x: Double(index) * (barWidth + gap),
                        y: height - barHeight,
                        width: barWidth,
                        height: barHeight
                    )
                    ctx.fill(
                        Path(roundedRect: rect, cornerRadius: barWidth / 2),
                        with: .color(colour.opacity(0.22 + 0.18 * energy))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func frac(_ value: Double) -> Double {
        value - floor(value)
    }
}
