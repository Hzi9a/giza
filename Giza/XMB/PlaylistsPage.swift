import SwiftUI

struct PlaylistsPage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onOpen: (UUID) -> Void

    @ObservedObject private var playlists = Playlists.shared
    @State private var pendingDelete: Playlist?

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text("Playlists")
                    .ps3Ink(26)

                if playlists.items.isEmpty {
                    Text("No playlists yet. Use + in the player to make one.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(playlists.items) { playlist in
                                Button {
                                    onOpen(playlist.id)
                                    Sounds.shared.play(.confirm)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "music.note.list")
                                            .font(.system(size: 13, weight: .light))
                                            .frame(width: 20)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(playlist.name)
                                                .font(.system(size: 15, weight: .regular))
                                            Text("\(playlist.tracks.count) tracks")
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
                                .onLongPressGesture(minimumDuration: 0.5) {
                                    pendingDelete = playlist
                                    Sounds.shared.play(.tick)
                                }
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
        .alert(item: $pendingDelete) { playlist in
            Alert(
                title: Text("Delete playlist?"),
                message: Text(playlist.name),
                primaryButton: .destructive(Text("Delete")) {
                    playlists.delete(playlist.id)
                },
                secondaryButton: .cancel()
            )
        }
    }
}

struct PlaylistPage: View {
    let playlistID: UUID
    let layout: XMBLayout
    let onBack: () -> Void
    let onPlay: (Track, [Track]) -> Void

    @ObservedObject private var playlists = Playlists.shared

    private var playlist: Playlist? {
        playlists.playlist(id: playlistID)
    }

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text(playlist?.name ?? "Playlist")
                    .ps3Ink(26)

                if let playlist {
                    if playlist.tracks.isEmpty {
                        Text("Empty. Use + in the player to add the current track.")
                            .font(.system(size: 12))
                            .foregroundColor(Palette.dim)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(playlist.tracks.enumerated()), id: \.element.id) { pair in
                                    TrackRow(track: pair.element, rowHeight: layout.rowHeight)
                                        .onTapGesture { onPlay(pair.element, playlist.tracks) }
                                        .onLongPressGesture(minimumDuration: 0.5) {
                                            playlists.remove(pair.element, from: playlistID)
                                            Sounds.shared.play(.back)
                                        }
                                }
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

struct PlaylistPickerSheet: View {
    let track: Track
    let layout: XMBLayout
    let onClose: () -> Void

    @ObservedObject private var playlists = Playlists.shared
    @State private var naming = false
    @State private var draft = ""

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.28))
                    .frame(width: 36, height: 4)
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                HStack {
                    Text("Add to playlist")
                        .font(.system(size: 15, weight: .light))
                    Spacer()
                    Text(track.title)
                        .font(.system(size: 10))
                        .foregroundColor(Palette.dim)
                        .lineLimit(1)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)

                ScrollView {
                    LazyVStack(spacing: 0) {
                        Button {
                            draft = ""
                            naming = true
                        } label: {
                            row("New playlist", "plus")
                        }
                        .buttonStyle(.plain)

                        ForEach(playlists.items) { playlist in
                            Button {
                                playlists.add(track, to: playlist.id)
                                Sounds.shared.play(.confirm)
                                onClose()
                            } label: {
                                row(playlist.name, "music.note.list")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(height: min(layout.size.height * 0.55, 380))
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 0.6)
            )
            .padding(.horizontal, 10)
            .padding(.bottom, layout.isLandscape ? 8 : 12)
            .frame(maxHeight: .infinity, alignment: .bottom)

            if naming {
                XMBKeyboard(
                    text: $draft,
                    layout: layout,
                    onSubmit: {
                        let playlist = playlists.create(draft)
                        playlists.add(track, to: playlist.id)
                        naming = false
                        onClose()
                    },
                    onClose: { naming = false }
                )
            }
        }
    }

    private func row(_ title: String, _ symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .light))
                .frame(width: 20)
            Text(title)
                .font(.system(size: 14, weight: .light))
            Spacer(minLength: 0)
        }
        .foregroundColor(.white.opacity(0.85))
        .frame(height: 44)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
    }
}
