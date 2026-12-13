import SwiftUI

struct TrackListPage: View {
    let title: String
    let tracks: [Track]
    let layout: XMBLayout
    let onBack: () -> Void
    let onOpen: (Track) -> Void

    @ObservedObject private var player = PlayerEngine.shared

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text(title)
                    .font(.system(size: 26, weight: .ultraLight))

                if tracks.isEmpty {
                    Text("Nothing here yet. Tap the heart on a track while it plays.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                        .padding(.top, 4)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(tracks.enumerated()), id: \.element.id) { pair in
                                TrackRow(track: pair.element,
                                         rowHeight: layout.rowHeight,
                                         isCurrent: player.current?.id == pair.element.id)
                                    .onTapGesture { onOpen(pair.element) }
                            }
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }
}
