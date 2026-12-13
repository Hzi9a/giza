import SwiftUI
import UIKit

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
                                        cover(playlist, size: 40)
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

    @ViewBuilder
    private func cover(_ playlist: Playlist, size: CGFloat) -> some View {
        if let data = playlist.coverData, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.18, style: .continuous))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                    .fill(.white.opacity(0.07))
                Image(systemName: "music.note.list")
                    .font(.system(size: size * 0.4, weight: .light))
                    .foregroundColor(.white.opacity(0.5))
            }
            .frame(width: size, height: size)
        }
    }
}

struct PlaylistPage: View {
    let playlistID: UUID
    let layout: XMBLayout
    let onBack: () -> Void
    let onPlay: (Track, [Track]) -> Void

    @ObservedObject private var playlists = Playlists.shared
    @ObservedObject private var media = MediaStore.shared

    @State private var editing = false
    @State private var showRename = false
    @State private var showPicker = false
    @State private var draft = ""

    private var playlist: Playlist? {
        playlists.playlist(id: playlistID)
    }

    private var downloadedCount: Int {
        playlist?.tracks.filter { media.isDownloaded($0.id) }.count ?? 0
    }

    private var downloadingCount: Int {
        playlist?.tracks.filter { media.progress[$0.id] != nil }.count ?? 0
    }

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 12) {
                BackButton(action: onBack)

                header

                if let playlist {
                    if playlist.tracks.isEmpty {
                        Text("Empty. Use + in the player to add the current track.")
                            .font(.system(size: 12))
                            .foregroundColor(Palette.dim)
                    } else {
                        trackList(playlist)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if showRename {
                XMBKeyboard(
                    text: $draft,
                    layout: layout,
                    onSubmit: {
                        playlists.rename(playlistID, to: draft)
                        showRename = false
                    },
                    onClose: { showRename = false }
                )
            }
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker { image in
                playlists.setCover(playlistID, data: ImageTools.coverData(image))
                showPicker = false
            }
        }
        .contentShape(Rectangle())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                coverButton

                VStack(alignment: .leading, spacing: 3) {
                    Text(playlist?.name ?? "Playlist")
                        .ps3Ink(22)
                        .lineLimit(1)
                    Text("\(playlist?.tracks.count ?? 0) tracks · \(downloadedCount) downloaded")
                        .font(.system(size: 10))
                        .foregroundColor(Palette.dim)
                }

                Spacer(minLength: 8)

                Button {
                    editing.toggle()
                    Sounds.shared.play(.tick)
                } label: {
                    Image(systemName: editing ? "checkmark" : "pencil")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                        .frame(width: 34, height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(.white.opacity(0.07))
                        )
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                actionChip("Download all", "arrow.down.circle") {
                    guard let playlist else { return }
                    media.downloadAll(playlist.tracks)
                    Sounds.shared.play(.confirm)
                }
                actionChip("Rename", "textformat") {
                    draft = playlist?.name ?? ""
                    showRename = true
                }
                actionChip("Cover", "photo") {
                    showPicker = true
                }
                Spacer(minLength: 0)
            }

            if downloadingCount > 0 {
                Text("Downloading \(downloadingCount)…")
                    .font(.system(size: 10))
                    .foregroundColor(Palette.dim)
            }
        }
    }

    private var coverButton: some View {
        Group {
            if let data = playlist?.coverData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(hue: 0.60, saturation: 0.45, brightness: 0.4),
                            Color(hue: 0.72, saturation: 0.55, brightness: 0.15),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note.list")
                        .font(.system(size: 22, weight: .light))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
        }
        .frame(width: 64, height: 64)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 0.7)
        )
        .onTapGesture { showPicker = true }
    }

    private func trackList(_ playlist: Playlist) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(playlist.tracks.enumerated()), id: \.element.id) { pair in
                    HStack(spacing: 8) {
                        TrackRow(track: pair.element, rowHeight: layout.rowHeight)
                            .onTapGesture {
                                if !editing {
                                    onPlay(pair.element, playlist.tracks)
                                }
                            }
                            .onLongPressGesture(minimumDuration: 0.5) {
                                playlists.remove(pair.element, from: playlistID)
                                Sounds.shared.play(.back)
                            }

                        if editing {
                            editButton("chevron.up") {
                                playlists.moveTrack(playlistID, from: pair.offset, to: pair.offset - 1)
                            }
                            editButton("chevron.down") {
                                playlists.moveTrack(playlistID, from: pair.offset, to: pair.offset + 1)
                            }
                            editButton("trash") {
                                playlists.remove(pair.element, from: playlistID)
                                Sounds.shared.play(.back)
                            }
                        }
                    }
                }
            }
        }
    }

    private func actionChip(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: .light))
            }
            .foregroundColor(.white.opacity(0.75))
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 0.6)
            )
        }
        .buttonStyle(.plain)
    }

    private func editButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
                .frame(width: 28, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
