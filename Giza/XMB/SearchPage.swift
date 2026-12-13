import SwiftUI

struct SearchPage: View {
    @ObservedObject var search: SearchModel
    let layout: XMBLayout
    let onBack: () -> Void
    let onOpen: (Track, [Track]) -> Void

    @State private var showKeyboard = false
    @State private var opening: String?

    private var tileSize: CGFloat {
        layout.isLandscape ? 116 : 138
    }

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 12) {
                BackButton(action: onBack)

                Button {
                    showKeyboard = true
                    Sounds.shared.play(.confirm)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.45))

                        Text(search.query.isEmpty ? "Search YouTube Music" : search.query)
                            .font(.system(size: 15, weight: .light))
                            .foregroundColor(search.query.isEmpty ? .white.opacity(0.35) : .white)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        if !search.query.isEmpty {
                            Button {
                                search.query = ""
                                search.schedule()
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundColor(.white.opacity(0.35))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(.white.opacity(0.07))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .stroke(.white.opacity(0.12), lineWidth: 0.6)
                    )
                }
                .buttonStyle(.plain)

                filterChips

                if search.query.count < 2 && !search.recent.isEmpty {
                    recentSearches
                }

                results

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if showKeyboard {
                XMBKeyboard(text: $search.query,
                            layout: layout,
                            onSubmit: {
                                showKeyboard = false
                                search.submit()
                            },
                            onClose: { showKeyboard = false })
                    .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .onChange(of: search.query) { _ in search.schedule() }
        .animation(.easeOut(duration: 0.18), value: showKeyboard)
    }

    private var filterChips: some View {
        HStack(spacing: 8) {
            ForEach(SearchFilter.allCases) { filter in
                Button {
                    search.setFilter(filter)
                    Sounds.shared.play(.tick)
                } label: {
                    Text(filter.title)
                        .font(.system(size: 11, weight: search.filter == filter ? .regular : .light))
                        .foregroundColor(.white.opacity(search.filter == filter ? 1 : 0.55))
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(.white.opacity(search.filter == filter ? 0.14 : 0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(.white.opacity(search.filter == filter ? 0.35 : 0.10), lineWidth: 0.6)
                        )
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var results: some View {
        if let error = search.error {
            Text(error)
                .font(.system(size: 12))
                .foregroundColor(Palette.dim)
        } else if search.loading && search.results.isEmpty && search.entries.isEmpty {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .padding(.top, 10)
        } else if search.filter == .songs || search.filter == .videos {
            if search.results.isEmpty {
                hint
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(search.results.enumerated()), id: \.element.id) { pair in
                            TrackRow(track: pair.element, rowHeight: layout.rowHeight)
                                .onTapGesture { onOpen(pair.element, search.results) }
                        }
                    }
                }
            }
        } else {
            if search.entries.isEmpty {
                hint
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: tileSize), spacing: 12)],
                              alignment: .leading,
                              spacing: 12) {
                        ForEach(search.entries) { entry in
                            entryTile(entry)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private var hint: some View {
        Text(search.query.count < 2
             ? "Search YouTube Music. Results preview as you type."
             : "No results.")
            .font(.system(size: 12))
            .foregroundColor(Palette.dim)
    }

    private var recentSearches: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Recent")
                .font(.system(size: 10))
                .foregroundColor(Palette.dim)
                .padding(.top, 2)

            ForEach(Array(search.recent.prefix(6).enumerated()), id: \.offset) { pair in
                Button {
                    search.use(pair.element)
                    Sounds.shared.play(.tick)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "clock")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.35))
                        Text(pair.element)
                            .font(.system(size: 13, weight: .light))
                            .foregroundColor(.white.opacity(0.7))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .frame(height: 32)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func entryTile(_ entry: HomeTile) -> some View {
        Button {
            open(entry)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ZStack {
                    Artwork(url: entry.artwork, size: tileSize, radius: tileSize * 0.10)
                    if opening == entry.id {
                        Color.black.opacity(0.45)
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }
                }
                .frame(width: tileSize, height: tileSize)

                Text(entry.title)
                    .font(.system(size: 12, weight: .regular))
                    .lineLimit(1)
                Text(entry.subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(Palette.dim)
                    .lineLimit(1)
            }
            .frame(width: tileSize, alignment: .leading)
            .foregroundColor(.white.opacity(0.9))
        }
        .buttonStyle(.plain)
    }

    private func open(_ entry: HomeTile) {
        guard opening == nil else { return }
        opening = entry.id
        Sounds.shared.play(.confirm)

        Task {
            do {
                let tracks = try await InnerTube.shared.browseTracks(entry.browseId)
                await MainActor.run {
                    opening = nil
                    if let first = tracks.first {
                        onOpen(first, tracks)
                    }
                }
            } catch {
                await MainActor.run { opening = nil }
            }
        }
    }
}
