import SwiftUI

struct NowPlayingPage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onQueue: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var library = Library.shared

    private var hue: Double { player.coverHue ?? 0.62 }

    var body: some View {
        ZStack {
            WaveView(tint: hue)

            if let track = player.current {
                Group {
                    if layout.isLandscape {
                        landscape(track)
                    } else {
                        portrait(track)
                    }
                }
                .padding(.horizontal, layout.margin)
                .padding(.vertical, 12)
            } else {
                empty
            }
        }
        .contentShape(Rectangle())
    }

    // MARK: - Portrait

    private func portrait(_ track: Track) -> some View {
        let side = min(layout.size.width * 0.62, 250)
        return VStack(spacing: 0) {
            HStack {
                BackButton(action: onBack)
                Spacer()
            }

            Spacer(minLength: 10)

            Artwork(url: track.artworkURL(size: 700), size: side, radius: side * 0.09, glowHue: hue)

            Spacer(minLength: 16)

            titleBlock(track, centred: true)

            progress
                .padding(.top, 12)

            transport(track)
                .padding(.top, 2)

            Spacer(minLength: 0)

            hints
        }
    }

    // MARK: - Landscape

    private func landscape(_ track: Track) -> some View {
        let side = min(layout.size.height - 44, 330)
        return HStack(alignment: .center, spacing: 24) {
            Artwork(url: track.artworkURL(size: 700), size: side, radius: side * 0.10, glowHue: hue)

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    BackButton(action: onBack)
                    Spacer()
                }
                titleBlock(track, centred: false)
                progress
                    .padding(.top, 2)
                transport(track)
                Spacer(minLength: 0)
                hints
            }
        }
    }

    // MARK: - Pieces

    private func titleBlock(_ track: Track, centred: Bool) -> some View {
        VStack(alignment: centred ? .center : .leading, spacing: 3) {
            Text(track.title)
                .font(.system(size: 19, weight: .light))
                .lineLimit(2)
                .multilineTextAlignment(centred ? .center : .leading)
            Text(track.subtitle)
                .font(.system(size: 11))
                .foregroundColor(Palette.dim)
                .lineLimit(1)
        }
        .frame(maxWidth: centred ? .infinity : nil)
    }

    private func transport(_ track: Track) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            row(player.isPlaying ? .pause : .play, player.isPlaying ? "Pause" : "Play") {
                player.toggle()
                Sounds.shared.play(.confirm)
            }
            row(.next, "Next") {
                player.advance()
                Sounds.shared.play(.tick)
            }
            row(.previous, "Previous") {
                player.previous()
                Sounds.shared.play(.tick)
            }
            row(.queue, "Queue (\(player.queue.count))") {
                Sounds.shared.play(.confirm)
                onQueue()
            }
            row(.signal, "Start radio") {
                Sounds.shared.play(.confirm)
                player.startRadio()
            }
            row(.heart, library.isFavourite(track) ? "In favourites" : "Add to favourites",
                highlight: library.isFavourite(track)) {
                library.toggle(track)
                Sounds.shared.play(.tick)
            }
        }
    }

    private func row(_ kind: GlyphKind, _ title: String, highlight: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ControlGlyph(kind: kind, size: layout.isLandscape ? 13 : 14)
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: .light))
                Spacer(minLength: 0)
            }
            .foregroundColor(.white.opacity(highlight ? 1 : 0.85))
            .frame(height: layout.isLandscape ? 31 : 34)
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
                        .fill(Color(hue: hue, saturation: 0.55, brightness: 1))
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

    private var hints: some View {
        HStack(spacing: 14) {
            Spacer(minLength: 0)
            PSHint(glyph: .circle, label: "Back")
            PSHint(glyph: .cross, label: "Play")
        }
    }

    private var empty: some View {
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

    private func timeText(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
