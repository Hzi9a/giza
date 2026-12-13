import SwiftUI

struct HomePage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onPlay: (Track, [Track]) -> Void

    @ObservedObject private var library = Library.shared
    @ObservedObject private var history = History.shared

    @State private var forYou: [Track] = []
    @State private var seedTitle: String?
    @State private var seedTracks: [Track] = []
    @State private var shelves: [HomeShelf] = []
    @State private var loading = true
    @State private var error: String?
    @State private var opening: String?

    private var tileSize: CGFloat {
        layout.isLandscape ? 96 : 108
    }

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 12) {
                BackButton(action: onBack)
                Text("Home")
                    .ps3Ink(26)

                if loading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .padding(.top, 8)
                } else if forYou.isEmpty && seedTracks.isEmpty && shelves.isEmpty {
                    Text("Nothing to recommend yet. Play or like a few tracks and Home will fill up.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if !forYou.isEmpty {
                                trackShelf("For you", tracks: forYou)
                            }
                            if !history.items.isEmpty {
                                trackShelf("Recently played", tracks: Array(history.items.prefix(12)))
                            }
                            if !seedTracks.isEmpty {
                                trackShelf("Because you like \(seedTitle ?? "this")", tracks: seedTracks)
                            }
                            ForEach(shelves) { shelf in
                                browseShelf(shelf)
                            }
                        }
                        .padding(.bottom, 10)
                    }
                }

                if let error {
                    Text(error)
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.45))
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .task { await load() }
    }

    private func trackShelf(_ title: String, tracks: [Track]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.72))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(tracks) { track in
                        Button {
                            onPlay(track, tracks)
                            Sounds.shared.play(.confirm)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Artwork(url: track.artworkURL(size: 300),
                                        size: tileSize,
                                        radius: tileSize * 0.10)
                                Text(track.title)
                                    .font(.system(size: 11, weight: .regular))
                                    .lineLimit(1)
                                Text(track.artist)
                                    .font(.system(size: 9))
                                    .foregroundColor(Palette.dim)
                                    .lineLimit(1)
                            }
                            .frame(width: tileSize, alignment: .leading)
                            .foregroundColor(.white.opacity(0.9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func browseShelf(_ shelf: HomeShelf) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(shelf.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.72))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(shelf.tiles) { tile in
                        Button {
                            open(tile)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                ZStack {
                                    Artwork(url: tile.artwork, size: tileSize, radius: tileSize * 0.10)
                                    if opening == tile.id {
                                        Color.black.opacity(0.45)
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    }
                                }
                                .frame(width: tileSize, height: tileSize)

                                Text(tile.title)
                                    .font(.system(size: 11, weight: .regular))
                                    .lineLimit(1)
                                Text(tile.subtitle)
                                    .font(.system(size: 9))
                                    .foregroundColor(Palette.dim)
                                    .lineLimit(1)
                            }
                            .frame(width: tileSize, alignment: .leading)
                            .foregroundColor(.white.opacity(0.9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func open(_ tile: HomeTile) {
        guard opening == nil else { return }
        opening = tile.id
        Sounds.shared.play(.confirm)

        Task {
            do {
                let tracks = try await InnerTube.shared.browseTracks(tile.browseId)
                await MainActor.run {
                    opening = nil
                    if let first = tracks.first {
                        onPlay(first, tracks)
                    } else {
                        error = "Nothing to play in \(tile.title)"
                    }
                }
            } catch {
                await MainActor.run {
                    opening = nil
                    self.error = "Could not open \(tile.title)"
                }
            }
        }
    }

    private func load() async {
        let favourites = library.favourites
        let recent = history.items

        let local = Recommendations.forYou(favourites: favourites,
                                           history: recent,
                                           plays: history.plays)
        await MainActor.run { forYou = local }

        if let artist = Recommendations.favouriteArtist(favourites: favourites,
                                                        history: recent,
                                                        plays: history.plays),
           let seed = (favourites + recent).first(where: { $0.artist == artist }) {
            await MainActor.run { seedTitle = artist }
            if let tracks = try? await InnerTube.shared.radio(for: seed.id) {
                await MainActor.run { seedTracks = Array(tracks.prefix(12)) }
            }
        }

        do {
            let home = try await InnerTube.shared.home()
            await MainActor.run {
                shelves = home
                loading = false
            }
        } catch {
            await MainActor.run {
                loading = false
                if forYou.isEmpty && seedTracks.isEmpty && shelves.isEmpty {
                    self.error = "Could not load Home"
                }
            }
        }
    }
}
