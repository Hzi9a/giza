import SwiftUI

/// Queue as a bottom drawer, so it never replaces the player.
struct QueueSheet: View {
    let layout: XMBLayout
    let onClose: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @State private var saved = false

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.white.opacity(0.28))
                .frame(width: 36, height: 4)
                .padding(.top, 8)
                .padding(.bottom, 8)

            HStack {
                Text("Queue")
                    .font(.system(size: 15, weight: .light))
                Spacer()

                if saved {
                    Text("Saved")
                        .font(.system(size: 10))
                        .foregroundColor(Palette.dim)
                }

                Button {
                    saveQueue()
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.55))
                }
                .buttonStyle(.plain)

                Button {
                    player.toggleShuffle()
                    Sounds.shared.play(.tick)
                } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(player.shuffleEnabled ? .white : .white.opacity(0.35))
                }
                .buttonStyle(.plain)

                Button {
                    player.cycleRepeat()
                    Sounds.shared.play(.tick)
                } label: {
                    Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(player.repeatMode == .off ? .white.opacity(0.35) : .white)
                }
                .buttonStyle(.plain)

                Text("\(player.queue.count) tracks")
                    .font(.system(size: 10))
                    .foregroundColor(Palette.dim)
                    .padding(.leading, 6)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(player.queue.enumerated()), id: \.element.id) { pair in
                        TrackRow(track: pair.element,
                                 rowHeight: 48,
                                 isCurrent: pair.offset == player.index)
                            .padding(.horizontal, 16)
                            .onTapGesture {
                                player.jump(to: pair.offset)
                                Sounds.shared.play(.confirm)
                            }
                    }
                }
            }
        }
        .frame(height: sheetHeight)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.6)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, layout.isLandscape ? 8 : 12)
    }

    private var sheetHeight: CGFloat {
        layout.isLandscape
            ? min(layout.size.height * 0.74, 300)
            : min(layout.size.height * 0.52, 420)
    }

    private func saveQueue() {
        guard !player.queue.isEmpty else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM HH:mm"
        let playlist = Playlists.shared.create("Queue \(formatter.string(from: Date()))")
        for track in player.queue {
            Playlists.shared.add(track, to: playlist.id)
        }
        saved = true
        Sounds.shared.play(.confirm)
    }
}
