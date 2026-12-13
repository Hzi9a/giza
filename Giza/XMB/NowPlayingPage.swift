import SwiftUI

struct NowPlayingPage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var library = Library.shared
    @ObservedObject private var media = MediaStore.shared

    @State private var showQueue = false

    private var hue: Double { player.coverHue ?? 0.62 }

    var body: some View {
        ZStack {
            WaveView(tint: hue)

            VisualizerView(hue: hue, active: player.isPlaying)
                .frame(height: layout.isLandscape ? 70 : 110)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, layout.isLandscape ? 4 : 10)
                .opacity(0.75)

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

            if showQueue {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture { showQueue = false }

                VStack(spacing: 0) {
                    Spacer()
                    QueueSheet(layout: layout) { showQueue = false }
                }
                .transition(.move(edge: .bottom))
            }
        }
        .animation(.easeOut(duration: 0.24), value: showQueue)
        .contentShape(Rectangle())
    }

    // MARK: - Portrait

    private func portrait(_ track: Track) -> some View {
        let side = min(layout.size.width * 0.60, 240)
        return VStack(spacing: 0) {
            HStack {
                BackButton(action: onBack)
                Spacer()
            }

            Spacer(minLength: 8)

            Artwork(url: track.artworkURL(size: 700), size: side, radius: side * 0.09, glowHue: hue)

            Spacer(minLength: 14)

            titleBlock(track, centred: true)

            progress
                .padding(.top, 12)

            controls(track)
                .padding(.top, 14)

            Spacer(minLength: 0)
        }
    }

    // MARK: - Landscape

    private func landscape(_ track: Track) -> some View {
        let side = min(layout.size.height - 44, 300)
        return HStack(spacing: 26) {
            Artwork(url: track.artworkURL(size: 700), size: side, radius: side * 0.10, glowHue: hue)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    BackButton(action: onBack)
                    Spacer()
                }
                titleBlock(track, centred: false)
                progress
                controls(track)
                Spacer(minLength: 0)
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

    private func controls(_ track: Track) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 22) {
                circleButton(.previous, size: 46, glyph: 16) {
                    player.previous()
                    Sounds.shared.play(.tick)
                }
                circleButton(player.isPlaying ? .pause : .play, size: 70, glyph: 26) {
                    player.toggle()
                    Sounds.shared.play(.confirm)
                }
                circleButton(.next, size: 46, glyph: 16) {
                    player.advance()
                    Sounds.shared.play(.tick)
                }
            }

            HStack(spacing: 16) {
                smallButton(.queue) { showQueue = true }
                smallButton(.signal) { player.startRadio() }
                smallButton(.download, active: !media.isDownloaded(track.id)) {
                    if media.isDownloaded(track.id) {
                        media.remove(track)
                    } else {
                        media.download(track)
                    }
                }
                smallButton(.heart, active: library.isFavourite(track)) {
                    library.toggle(track)
                    Sounds.shared.play(.tick)
                }
            }

            if let value = media.progress[track.id] {
                Text("Downloading \(Int(value * 100))%")
                    .font(.system(size: 10))
                    .foregroundColor(Palette.dim)
            } else if media.isDownloaded(track.id) {
                Text("Downloaded")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.42))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func circleButton(_ kind: GlyphKind, size: CGFloat, glyph: CGFloat,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.07))
                Circle()
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.8)
                ControlGlyph(kind: kind, size: glyph)
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private func smallButton(_ kind: GlyphKind, active: Bool = true,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.05))
                Circle()
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                ControlGlyph(kind: kind, size: 15)
                    .opacity(active ? 1 : 0.45)
            }
            .frame(width: 40, height: 40)
            .contentShape(Circle())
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
