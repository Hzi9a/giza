import SwiftUI

struct QueuePage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onSelect: (Int) -> Void

    @ObservedObject private var player = PlayerEngine.shared

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text("Queue")
                    .font(.system(size: 26, weight: .ultraLight))

                if player.queue.isEmpty {
                    Text("Nothing queued.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(player.queue.enumerated()), id: \.element.id) { pair in
                                TrackRow(track: pair.element,
                                         rowHeight: layout.rowHeight,
                                         isCurrent: pair.offset == player.index)
                                    .onTapGesture { onSelect(pair.offset) }
                            }
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
        }
        .contentShape(Rectangle())
    }
}
