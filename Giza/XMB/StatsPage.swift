import SwiftUI

struct StatsPage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @ObservedObject private var history = History.shared
    @ObservedObject private var library = Library.shared

    private var lookup: [String: Track] {
        var map: [String: Track] = [:]
        for track in library.favourites + history.items {
            map[track.id] = track
        }
        return map
    }

    private var topTracks: [(track: Track, plays: Int)] {
        let entries = history.plays.compactMap { id, count -> (track: Track, plays: Int)? in
            guard let track = lookup[id] else { return nil }
            return (track: track, plays: count)
        }
        return Array(entries.sorted { $0.plays > $1.plays }.prefix(10))
    }

    private var topArtists: [(name: String, plays: Int)] {
        var map: [String: Int] = [:]
        for (id, count) in history.plays {
            guard let track = lookup[id], !track.artist.isEmpty else { continue }
            map[track.artist, default: 0] += count
        }
        let entries = map.map { (name: $0.key, plays: $0.value) }
        return Array(entries.sorted { $0.plays > $1.plays }.prefix(10))
    }

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text("Stats")
                    .ps3Ink(26)

                if topTracks.isEmpty && topArtists.isEmpty {
                    Text("Play a few tracks and your listening stats appear here.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if !topArtists.isEmpty {
                                section("Top artists")
                                ForEach(Array(topArtists.enumerated()), id: \.offset) { pair in
                                    statRow(pair.offset + 1, pair.element.name, "\(pair.element.plays) plays")
                                }
                            }
                            if !topTracks.isEmpty {
                                section("Top tracks")
                                ForEach(Array(topTracks.enumerated()), id: \.offset) { pair in
                                    statRow(pair.offset + 1, pair.element.track.title,
                                            "\(pair.element.track.artist) · \(pair.element.plays) plays")
                                }
                            }
                        }
                        .padding(.bottom, 8)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.white.opacity(0.7))
            .padding(.top, 4)
    }

    private func statRow(_ rank: Int, _ title: String, _ subtitle: String) -> some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.system(size: 11, weight: .light))
                .foregroundColor(.white.opacity(0.35))
                .frame(width: 18, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .regular))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(Palette.dim)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .foregroundColor(.white.opacity(0.85))
        .frame(height: 40)
    }
}
