import SwiftUI

struct NowPlayingPage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onQueue: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var library = Library.shared

    var body: some View {
        ZStack {
            WaveView(tint: 0.62)

            if let track = player.current {
                VStack(alignment: .leading, spacing: 16) {
                    BackButton(action: onBack)

                    HStack(alignment: .center, spacing: 22) {
                        cover(track)
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(track.title)
                                    .font(.system(size: 18, weight: .light))
                                    .lineLimit(2)
                                Text(track.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundColor(Palette.dim)
                                    .lineLimit(1)
                            }
                            transport(track)
                        }
                        Spacer(minLength: 0)
                    }

                    progress

                    if player.loading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .padding(.top, 2)
                    }

                    if let message = player.message {
                        Text(message)
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.6))
                    }

                    Spacer(minLength: 0)
                }
                .padding(layout.margin)
            } else {
                VStack(spacing: 10) {
                    Text("Nothing playing")
                        .font(.system(size: 20, weight: .ultraLight))
                    Text("Pick a song from Search.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                    BackButton(action: onBack)
                        .padding(.top, 8)
                }
            }
        }
        .contentShape(Rectangle())
    }

    private var coverSide: CGFloat {
        layout.isLandscape ? layout.size.height * 0.50 : min(layout.size.width * 0.42, 200)
    }

    private func cover(_ track: Track) -> some View {
        AsyncImage(url: track.artworkURL(size: 600)) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(hue: 0.60, saturation: 0.5, brightness: 0.45),
                            Color(hue: 0.72, saturation: 0.6, brightness: 0.15),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: coverSide * 0.28, weight: .ultraLight))
                        .foregroundColor(.white.opacity(0.28))
                }
            }
        }
        .frame(width: coverSide, height: coverSide)
        .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        .shadow(color: .black.opacity(0.6), radius: 24, y: 12)
    }

    private func transport(_ track: Track) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            row(player.isPlaying ? "pause.fill" : "play.fill",
                player.isPlaying ? "Pause" : "Play") {
                player.toggle()
                Sounds.shared.play(.confirm)
            }
            row("forward.fill", "Next") {
                player.advance()
                Sounds.shared.play(.tick)
            }
            row("backward.fill", "Previous") {
                player.previous()
                Sounds.shared.play(.tick)
            }
            row("list.bullet", "Queue (\(player.queue.count))") {
                Sounds.shared.play(.confirm)
                onQueue()
            }
            row("dot.radiowaves.left.and.right", "Start radio") {
                Sounds.shared.play(.confirm)
                player.startRadio()
            }
            row(library.isFavourite(track) ? "heart.fill" : "heart",
                library.isFavourite(track) ? "In favourites" : "Add to favourites") {
                library.toggle(track)
                Sounds.shared.play(.tick)
            }
        }
    }

    private func row(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 12))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: .light))
                Spacer(minLength: 0)
            }
            .foregroundColor(.white.opacity(0.85))
            .frame(height: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var progress: some View {
        let fraction = player.duration > 0 ? min(1, player.elapsed / player.duration) : 0
        return VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(height: 2)
                    Capsule()
                        .fill(Color.white.opacity(0.85))
                        .frame(width: max(CGFloat(0), geo.size.width * CGFloat(fraction)), height: 2)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { value in
                            guard player.duration > 0, geo.size.width > 0 else { return }
                            let ratio = min(1, max(0, value.location.x / geo.size.width))
                            player.seek(to: Double(ratio) * player.duration)
                        }
                )
            }
            .frame(height: 16)

            HStack {
                Text(timeText(player.elapsed))
                Spacer()
                Text(timeText(player.duration))
            }
            .font(.system(size: 10))
            .foregroundColor(Palette.dim)
        }
    }

    private func timeText(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
