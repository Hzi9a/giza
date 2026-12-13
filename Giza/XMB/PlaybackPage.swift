import SwiftUI

struct PlaybackPage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var media = MediaStore.shared
    @AppStorage("giza.screensaver") private var screensaver: Double = 60

    @State private var selectedSleep: Int?
    @State private var cacheCleared = false

    private let sleepOptions = [15, 30, 60, 90]
    private let speeds: [Float] = [0.75, 1, 1.25, 1.5]

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 16) {
                BackButton(action: onBack)
                Text("Playback")
                    .ps3Ink(26)

                Text("Sleep timer")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)

                HStack(spacing: 8) {
                    ForEach(sleepOptions, id: \.self) { minutes in
                        chip("\(minutes)m", selected: selectedSleep == minutes) {
                            selectedSleep = minutes
                            player.setSleepTimer(minutes: minutes)
                            Sounds.shared.play(.confirm)
                        }
                    }
                    chip("Off", selected: selectedSleep == nil) {
                        selectedSleep = nil
                        player.setSleepTimer(minutes: nil)
                        Sounds.shared.play(.tick)
                    }
                }

                if let remaining = player.sleepRemaining {
                    Text("Pauses in \(max(1, Int(remaining / 60))) min")
                        .font(.system(size: 10))
                        .foregroundColor(Palette.dim)
                }

                chip("End of track", selected: player.sleepAtTrackEnd) {
                    player.setSleepAtTrackEnd(!player.sleepAtTrackEnd)
                    Sounds.shared.play(.tick)
                }
                .padding(.top, 2)

                Text("Speed")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)
                    .padding(.top, 6)

                HStack(spacing: 8) {
                    ForEach(speeds, id: \.self) { value in
                        chip(String(format: "%g×", Double(value)), selected: abs(player.speed - value) < 0.01) {
                            player.setSpeed(value)
                            Sounds.shared.play(.tick)
                        }
                    }
                }

                Text("Screen saver")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)
                    .padding(.top, 6)

                HStack(spacing: 8) {
                    chip("30s", selected: abs(screensaver - 30) < 0.1) { screensaver = 30 }
                    chip("1m", selected: abs(screensaver - 60) < 0.1) { screensaver = 60 }
                    chip("2m", selected: abs(screensaver - 120) < 0.1) { screensaver = 120 }
                    chip("Off", selected: screensaver == 0) { screensaver = 0 }
                }

                Text("Offline")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)
                    .padding(.top, 6)

                Text("\(media.downloads.count) tracks downloaded")
                    .font(.system(size: 13, weight: .light))
                    .foregroundColor(.white.opacity(0.8))

                Button {
                    MediaStore.shared.clearStreamCache()
                    cacheCleared = true
                    Sounds.shared.play(.confirm)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "trash")
                            .font(.system(size: 12, weight: .light))
                            .frame(width: 18)
                        Text(cacheCleared ? "Stream cache cleared" : "Clear stream cache")
                            .font(.system(size: 13, weight: .light))
                        Spacer(minLength: 0)
                    }
                    .foregroundColor(.white.opacity(0.8))
                    .frame(height: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Text("Audio is AAC from YouTube Music. Streams are fetched to disk before playing; downloads stay until you remove them.")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.4))
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: selected ? .regular : .light))
                .foregroundColor(.white.opacity(selected ? 1 : 0.65))
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(.white.opacity(selected ? 0.16 : 0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(.white.opacity(selected ? 0.4 : 0.12), lineWidth: 0.6)
                )
        }
        .buttonStyle(.plain)
    }
}
