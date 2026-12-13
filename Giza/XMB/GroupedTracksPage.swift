import SwiftUI

/// Albums or Artists built from what the app already knows (favourites and
/// history), so the sections are useful before the browse API lands.
struct GroupedTracksPage: View {
    enum Mode {
        case albums
        case artists
    }

    let mode: Mode
    let tracks: [Track]
    let layout: XMBLayout
    let onBack: () -> Void
    let onOpen: (String, [Track]) -> Void

    private var groups: [(name: String, tracks: [Track])] {
        var map: [String: [Track]] = [:]

        for track in tracks {
            let key: String
            switch mode {
            case .albums:
                key = track.album ?? ""
            case .artists:
                key = track.artist
            }
            guard !key.isEmpty else { continue }
            map[key, default: []].append(track)
        }

        return map
            .map { (name: $0.key, tracks: $0.value) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text(mode == .albums ? "Albums" : "Artists")
                    .ps3Ink(26)

                if groups.isEmpty {
                    Text("Nothing here yet. Like or play a track first.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(groups.enumerated()), id: \.offset) { pair in
                                Button {
                                    onOpen(pair.element.name, pair.element.tracks)
                                    Sounds.shared.play(.confirm)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: mode == .albums ? "square.stack" : "music.mic")
                                            .font(.system(size: 13, weight: .light))
                                            .frame(width: 20)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(pair.element.name)
                                                .font(.system(size: 15, weight: .regular))
                                                .lineLimit(1)
                                            Text("\(pair.element.tracks.count) tracks")
                                                .font(.system(size: 11))
                                                .foregroundColor(Palette.dim)
                                        }
                                        Spacer(minLength: 8)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 11))
                                            .foregroundColor(Palette.dim)
                                    }
                                    .foregroundColor(.white.opacity(0.85))
                                    .frame(height: layout.rowHeight)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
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
