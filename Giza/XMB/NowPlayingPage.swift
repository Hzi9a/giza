import Combine
import SwiftUI

struct NowPlayingPage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var library = Library.shared
    @ObservedObject private var media = MediaStore.shared
    @ObservedObject private var theme = ThemeStore.shared

    @State private var controlsVisible = false
    @State private var lastInteraction = Date()
    @State private var showQueue = false
    @State private var showLyrics = false
    @State private var showPlaylists = false
    @State private var lyrics: [LyricLine] = []

    private static let hideTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var hue: Double { player.coverHue ?? theme.hue }

    var body: some View {
        ZStack {
            if player.videoActive {
                VideoLayer(player: player.avPlayer)
                    .ignoresSafeArea()
            } else {
                WaveView(tint: hue)

                VisualizerView(hue: hue, active: player.isPlaying)
                    .frame(height: layout.isLandscape ? 64 : 100)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, layout.isLandscape ? 2 : 8)
                    .opacity(0.7)
            }

            Color.clear
                .contentShape(Rectangle())
                .allowsHitTesting(!controlsVisible)
                .onTapGesture { reveal() }

            if let track = player.current {
                if controlsVisible {
                    controls(track)
                        .transition(.opacity)
                        .simultaneousGesture(TapGesture().onEnded { lastInteraction = Date() })
                } else {
                    idle(track)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
            } else {
                empty
            }

            if showQueue {
                sheetLayer {
                    QueueSheet(layout: layout) { showQueue = false }
                }
            }

            if showLyrics {
                sheetLayer {
                    LyricsSheet(lines: lyrics, elapsed: player.elapsed, layout: layout) {
                        showLyrics = false
                    }
                }
            }

            if showPlaylists, let track = player.current {
                sheetLayer {
                    PlaylistPickerSheet(track: track, layout: layout) {
                        showPlaylists = false
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.22), value: controlsVisible)
        .animation(.easeOut(duration: 0.24), value: showQueue)
        .animation(.easeOut(duration: 0.24), value: showLyrics)
        .onReceive(Self.hideTimer) { now in
            guard controlsVisible, !showQueue, !showLyrics else { return }
            if now.timeIntervalSince(lastInteraction) > 5 {
                controlsVisible = false
            }
        }
        .task(id: player.current?.id) {
            guard let track = player.current else {
                await MainActor.run { lyrics = [] }
                return
            }
            let found = await LyricsService.shared.lyrics(for: track)
            await MainActor.run { lyrics = found }
        }
        .contentShape(Rectangle())
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Idle (PS3 player: cover bottom-left, shiny text)

    private func idle(_ track: Track) -> some View {
        VStack {
            Spacer()
            HStack(alignment: .bottom, spacing: 14) {
                Artwork(url: track.artworkURL(size: 300),
                        size: idleCover,
                        radius: idleCover * 0.10,
                        glowHue: hue)

                VStack(alignment: .leading, spacing: 4) {
                    Text(track.title)
                        .ps3Ink(17)
                        .lineLimit(1)
                    Text(track.subtitle)
                        .font(.system(size: 11, weight: .light))
                        .foregroundColor(.white.opacity(0.55))
                        .lineLimit(1)
                    Text("\(timeText(player.elapsed)) / \(timeText(player.duration))")
                        .font(.system(size: 10, weight: .light))
                        .foregroundColor(.white.opacity(0.38))
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
            .padding(layout.margin)
        }
    }

    private var idleCover: CGFloat {
        min(layout.size.width * (layout.isLandscape ? 0.22 : 0.30), 130)
    }

    // MARK: - Controls

    @ViewBuilder
    private func controls(_ track: Track) -> some View {
        if layout.isLandscape {
            landscapeControls(track)
        } else {
            portraitControls(track)
        }
    }

    private func portraitControls(_ track: Track) -> some View {
        let side = min(layout.size.width * 0.58, 230)
        return VStack(spacing: 0) {
            HStack {
                BackButton(action: onBack)
                Spacer()
            }

            Spacer(minLength: 6)

            Artwork(url: track.artworkURL(size: 700), size: side, radius: side * 0.09, glowHue: hue)

            Spacer(minLength: 12)

            titleBlock(track, centred: true)

            progress
                .padding(.top, 10)

            buttons(track)
                .padding(.top, 12)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, layout.margin)
        .padding(.vertical, 12)
    }

    private func landscapeControls(_ track: Track) -> some View {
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
                buttons(track)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, layout.margin)
        .padding(.vertical, 12)
    }

    private func titleBlock(_ track: Track, centred: Bool) -> some View {
        VStack(alignment: centred ? .center : .leading, spacing: 3) {
            Text(track.title)
                .ps3Ink(19)
                .lineLimit(2)
                .multilineTextAlignment(centred ? .center : .leading)
            Text(track.subtitle)
                .font(.system(size: 11, weight: .light))
                .foregroundColor(Palette.dim)
                .lineLimit(1)
        }
        .frame(maxWidth: centred ? .infinity : nil)
    }

    private func buttons(_ track: Track) -> some View {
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

            HStack(spacing: 12) {
                smallButton(.queue) { showQueue = true }
                smallButton(.lyrics) { showLyrics = true }
                smallButton(.plus) { showPlaylists = true }
                symbolButton(player.videoActive ? "play.rectangle.fill" : "play.rectangle",
                             active: player.videoActive) {
                    player.toggleVideo()
                }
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

            if let message = player.message {
                Text(message)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func circleButton(_ kind: GlyphKind, size: CGFloat, glyph: CGFloat,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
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
            .frame(width: 38, height: 38)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private func symbolButton(_ name: String, active: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.05))
                Circle()
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                Image(systemName: name)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white.opacity(active ? 1 : 0.55))
            }
            .frame(width: 38, height: 38)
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
                            lastInteraction = Date()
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

    @ViewBuilder
    private func sheetLayer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        Color.black.opacity(0.35)
            .ignoresSafeArea()
            .onTapGesture {
                showQueue = false
                showLyrics = false
            }

        VStack(spacing: 0) {
            Spacer()
            content()
        }
        .transition(.move(edge: .bottom))
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Text("Nothing playing")
                .ps3Ink(20)
            Text("Pick a song from Search.")
                .font(.system(size: 12))
                .foregroundColor(Palette.dim)
            BackButton(action: onBack)
                .padding(.top, 8)
        }
    }

    private func reveal() {
        controlsVisible = true
        lastInteraction = Date()
    }

    private func timeText(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
