import SwiftUI

struct NowPlayingPage: View {
    let track: XMBItem
    let onBack: () -> Void

    @State private var playing = true
    @State private var progress: Double = 0.37

    var body: some View {
        ZStack {
            WaveView(tint: 0.62)

            VStack(alignment: .leading, spacing: 22) {
                Button(action: onBack) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .font(.system(size: 13, weight: .light))
                    .foregroundColor(.white.opacity(0.7))
                }
                .buttonStyle(.plain)

                HStack(alignment: .top, spacing: 22) {
                    cover
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(track.title)
                                .font(.system(size: 19, weight: .light))
                                .lineLimit(2)
                            Text(track.subtitle ?? "Unknown artist")
                                .font(.system(size: 12))
                                .foregroundColor(Palette.dim)
                        }
                        transport
                    }
                    Spacer(minLength: 0)
                }

                progressBar

                Spacer(minLength: 0)

                Text("DEMO · M0.5")
                    .font(.system(size: 9, weight: .light))
                    .foregroundColor(.white.opacity(0.25))
            }
            .padding(24)
        }
        .contentShape(Rectangle())
    }

    private var cover: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hue: 0.60, saturation: 0.5, brightness: 0.55),
                            Color(hue: 0.72, saturation: 0.6, brightness: 0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "music.note")
                .font(.system(size: 46, weight: .ultraLight))
                .foregroundColor(.white.opacity(0.35))
            LinearGradient(
                colors: [.white.opacity(0.16), .clear, .white.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        }
        .frame(width: 168, height: 168)
        .shadow(color: .black.opacity(0.55), radius: 26, y: 14)
    }

    private var transport: some View {
        VStack(alignment: .leading, spacing: 0) {
            transportRow(playing ? "pause" : "play.fill", playing ? "Pause" : "Play") {
                playing.toggle()
                Sounds.shared.play(.confirm)
            }
            transportRow("forward.end", "Next") { Sounds.shared.play(.tick) }
            transportRow("backward.end", "Previous") { Sounds.shared.play(.tick) }
            transportRow("list.bullet", "Queue") { Sounds.shared.play(.tick) }
            transportRow("text.quote", "Lyrics") { Sounds.shared.play(.tick) }
        }
    }

    private func transportRow(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .light))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: .light))
                Spacer(minLength: 0)
            }
            .foregroundColor(.white.opacity(0.85))
            .frame(height: 42)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var progressBar: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.15))
                        .frame(height: 2)
                    Capsule()
                        .fill(Color(hue: 0.6, saturation: 0.5, brightness: 1))
                        .frame(width: max(0, geo.size.width * progress), height: 2)
                }
            }
            .frame(height: 2)

            HStack {
                Text("1:24")
                Spacer()
                Text(track.duration ?? "3:41")
            }
            .font(.system(size: 10))
            .foregroundColor(Palette.dim)
        }
    }
}
