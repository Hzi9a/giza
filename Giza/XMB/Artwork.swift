import SwiftUI

/// Album art with a modern squircle contour, a specular gloss and an optional
/// glow tinted by the cover's own colour.
struct Artwork: View {
    let url: URL?
    let size: CGFloat
    var radius: CGFloat? = nil
    var glowHue: Double? = nil

    private var corner: CGFloat {
        radius ?? max(4, size * 0.16)
    }

    var body: some View {
        content
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.50), .white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.7
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.16), .clear, .white.opacity(0.04)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .allowsHitTesting(false)
            )
            .shadow(color: glow, radius: size * 0.14)
            .shadow(color: .black.opacity(0.35), radius: size * 0.08, y: size * 0.03)
    }

    private var glow: Color {
        guard let glowHue else { return .clear }
        return Color(hue: glowHue, saturation: 0.62, brightness: 1).opacity(0.32)
    }

    private var content: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                placeholder
            }
        }
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hue: 0.60, saturation: 0.42, brightness: 0.34),
                    Color(hue: 0.72, saturation: 0.55, brightness: 0.12),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            ControlGlyph(kind: .play, size: max(10, size * 0.24))
                .opacity(0.25)
        }
    }
}
