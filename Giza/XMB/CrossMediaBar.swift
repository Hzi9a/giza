import Combine
import SwiftUI

struct CrossMediaBar: View {
    enum Route: Equatable {
        case search
        case liked(String)
        case nowPlaying
        case account
        case accountLiked
        case appearance
        case history
        case playlists
        case playlist(UUID)
        case albums
        case artists
        case playback
        case tracks(String, [Track])
        case scrobbling
        case local
        case home
        case stats
        case placeholder(String, String?)
    }

    @StateObject private var search = SearchModel()
    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var library = Library.shared
    @ObservedObject private var media = MediaStore.shared
    @ObservedObject private var account = AccountManager.shared
    @ObservedObject private var theme = ThemeStore.shared
    @ObservedObject private var history = History.shared
    @ObservedObject private var playlists = Playlists.shared
    @ObservedObject private var localLibrary = LocalLibrary.shared

    @State private var column = 0
    @State private var row = 0
    @State private var listOpen = true
    @State private var routes: [Route] = []
    @State private var optionItem: XMBItem?
    @State private var soundsOn = Sounds.shared.enabled
    @State private var idle = false
    @State private var lastActivity = Date()
    @AppStorage("giza.screensaver") private var screensaver: Double = 60

    private static let idleTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            let layout = XMBLayout(size: geo.size)

            ZStack {
                WaveView(tint: player.coverHue ?? theme.hue,
                         paused: !theme.waveEnabled || !routes.isEmpty)

                ClockView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.top, 14)
                    .padding(.trailing, 20)
                    .allowsHitTesting(false)

                cross(layout)

                if let route = routes.last {
                    page(route, layout: layout)
                        .zIndex(2)
                        .transition(.asymmetric(insertion: .move(edge: .trailing),
                                                removal: .move(edge: .trailing)))
                        .gesture(dismissGesture)
                }

                if let item = optionItem {
                    OptionsPullout(item: item, onDismiss: { optionItem = nil })
                        .zIndex(3)
                        .transition(.opacity)
                }

                // PS3 screen saver: the picture dims after a minute of no input.
                Color.black
                    .opacity(idle ? 0.74 : 0)
                    .ignoresSafeArea()
                    .allowsHitTesting(idle)
                    .onTapGesture { wake() }
                    .animation(.easeInOut(duration: idle ? 2.0 : 0.35), value: idle)
                    .zIndex(20)
            }
            .background(ActivityMonitor { wake() })
            .onReceive(Self.idleTimer) { now in
                guard !idle, screensaver > 0 else { return }
                if now.timeIntervalSince(lastActivity) > screensaver {
                    idle = true
                }
            }
            .animation(.easeOut(duration: 0.26), value: routes)
            .animation(.easeOut(duration: 0.16), value: optionItem)
        }
        .background(Color.black)
    }

    // MARK: - Columns

    private var columns: [XMBColumn] {
        var music: [XMBItem] = []
        if let track = player.current {
            music.append(
                XMBItem(title: "Now playing",
                        subtitle: track.title,
                        symbol: "play.circle.fill",
                        artwork: track.artworkURL(size: 150),
                        track: track,
                        action: .nowPlaying)
            )
        }
        music.append(contentsOf: [
            XMBItem(title: "Home", symbol: "house", action: .home),
            XMBItem(title: "Search", symbol: "magnifyingglass", action: .search),
            XMBItem(title: "Radio", symbol: "dot.radiowaves.left.and.right", action: .radio),
            XMBItem(title: "Albums", symbol: "square.stack", action: .albums),
            XMBItem(title: "Artists", symbol: "music.mic", action: .artists),
        ])

        var libraryItems = [
            XMBItem(title: "Liked songs",
                    subtitle: "\(library.favourites.count) tracks",
                    symbol: "heart.fill",
                    action: .liked("Liked songs")),
        ]
        if account.signedIn {
            libraryItems.append(
                XMBItem(title: "Liked on YouTube", symbol: "person.crop.circle", action: .accountLiked)
            )
        }
        libraryItems.append(
            XMBItem(title: "Recently played",
                    subtitle: "\(history.items.count) tracks",
                    symbol: "clock",
                    action: .history)
        )
        libraryItems.append(
            XMBItem(title: "Playlists",
                    subtitle: "\(playlists.items.count) playlists",
                    symbol: "music.note.list",
                    action: .playlists)
        )
        libraryItems.append(
            XMBItem(title: "Local files",
                    subtitle: "\(localLibrary.tracks.count) imported",
                    symbol: "folder",
                    action: .local)
        )
        libraryItems.append(
            XMBItem(title: "Stats",
                    subtitle: "\(history.plays.values.reduce(0, +)) plays",
                    symbol: "chart.bar",
                    action: .stats)
        )

        var downloadItems: [XMBItem] = media.downloads.map { track in
            XMBItem(title: track.title,
                    subtitle: track.artist,
                    artwork: track.artworkURL(size: 150),
                    track: track,
                    action: .track(track))
        }
        if downloadItems.isEmpty {
            downloadItems = [
                XMBItem(title: "Nothing downloaded yet",
                        subtitle: "Use the download button in the player",
                        action: .placeholder("Downloads", "Tap the download button in the player to keep a track offline.")),
            ]
        }

        return [
            XMBColumn(id: .music, items: music),
            XMBColumn(id: .library, items: libraryItems),
            XMBColumn(id: .downloads, items: downloadItems),
            XMBColumn(id: .together, items: [
                XMBItem(title: "Host a room", subtitle: "Needs the relay",
                        symbol: "person.badge.plus",
                        action: .placeholder("Host a room", "Listen Together needs the relay server.")),
                XMBItem(title: "Join a room", subtitle: "Needs a room code",
                        symbol: "arrow.right.to.line",
                        action: .placeholder("Join a room", "Listen Together needs the relay server.")),
            ]),
            XMBColumn(id: .settings, items: [
                XMBItem(title: "Account",
                        subtitle: account.signedIn ? "Signed in" : "Not signed in",
                        symbol: "person.crop.circle",
                        action: .account),
                XMBItem(title: "Appearance", symbol: "circle.lefthalf.filled",
                        action: .appearance),
                XMBItem(title: "Playback", symbol: "play.circle",
                        action: .playback),
                XMBItem(title: "Sounds",
                        subtitle: soundsOn ? "On" : "Off",
                        symbol: "speaker.wave.2",
                        action: .toggleSound),
                XMBItem(title: "Scrobbling",
                        subtitle: Scrobbler.shared.isEnabled ? "Connected" : "Off",
                        symbol: "arrow.up.right.circle",
                        action: .scrobbling),
                XMBItem(title: "About", symbol: "info.circle",
                        action: .placeholder("About", "Giza 0.7 — XMB music client. Streams use the visionOS identity, downloads are permanent, lyrics come from LRCLIB.")),
            ]),
        ]
    }

    private var current: XMBColumn {
        let all = columns
        return all[min(column, all.count - 1)]
    }

    /// Tracks the app already knows, for the Albums and Artists pages.
    private var knownTracks: [Track] {
        var seen = Set<String>()
        var result: [Track] = []
        for track in library.favourites + history.items {
            if seen.insert(track.id).inserted {
                result.append(track)
            }
        }
        return result
    }

    // MARK: - Cross

    private func cross(_ layout: XMBLayout) -> some View {
        let width = layout.size.width
        let height = layout.size.height
        let anchor = layout.listAnchor(column)
        let left = anchor - layout.tile / 2
        let right = width - layout.margin
        let listWidth = max(140, right - left)
        let rows = min(current.items.count, 6)
        let listHeight = CGFloat(rows) * layout.rowHeight
        let listTop = layout.listTop
        let selectedRow = min(row, max(0, current.items.count - 1))

        return ZStack {
            IconRow(columns: columns, selected: column, layout: layout,
                    hue: player.coverHue ?? theme.hue) { index in
                select(column: index)
            }
            .position(x: width / 2, y: layout.iconRowY + 6)

            if listOpen {
                ColumnList(
                    items: current.items,
                    selected: selectedRow,
                    layout: layout,
                    onSelect: { index in open(index: index) },
                    onLongPress: { index in showOptions(index: index) }
                )
                .frame(width: listWidth, height: listHeight, alignment: .topLeading)
                .position(x: left + listWidth / 2, y: listTop + listHeight / 2)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Text("swipe to move · hold for options")
                .font(.system(size: 9, weight: .light))
                .foregroundColor(.white.opacity(0.26))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 18)
                .padding(.bottom, layout.isLandscape ? 12 : 26)
                .allowsHitTesting(false)
        }
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .gesture(navigationGesture)
        .animation(.easeOut(duration: 0.18), value: listOpen)
        .animation(.easeOut(duration: 0.18), value: column)
    }

    // MARK: - Pages

    @ViewBuilder
    private func page(_ route: Route, layout: XMBLayout) -> some View {
        switch route {
        case .search:
            SearchPage(search: search, layout: layout, onBack: pop) { track, queue in
                player.play(track, queue: queue)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .liked(let title):
            TrackListPage(title: title, tracks: library.favourites, layout: layout, onBack: pop) { track in
                player.play(track, queue: library.favourites)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .nowPlaying:
            NowPlayingPage(layout: layout, onBack: pop)
        case .account:
            AccountPage(layout: layout, onBack: pop) {
                routes.append(.accountLiked)
            }
        case .accountLiked:
            AccountLikedPage(layout: layout, onBack: pop)
        case .appearance:
            AppearancePage(layout: layout, onBack: pop)
        case .history:
            TrackListPage(title: "Recently played", tracks: history.items,
                          layout: layout, onBack: pop) { track in
                player.play(track, queue: history.items)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .playlists:
            PlaylistsPage(layout: layout, onBack: pop) { id in
                routes.append(.playlist(id))
            }
        case .playlist(let id):
            PlaylistPage(playlistID: id, layout: layout, onBack: pop) { track, queue in
                player.play(track, queue: queue)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .albums:
            GroupedTracksPage(mode: .albums, tracks: knownTracks,
                              layout: layout, onBack: pop) { name, tracks in
                routes.append(.tracks(name, tracks))
            }
        case .artists:
            GroupedTracksPage(mode: .artists, tracks: knownTracks,
                              layout: layout, onBack: pop) { name, tracks in
                routes.append(.tracks(name, tracks))
            }
        case .playback:
            PlaybackPage(layout: layout, onBack: pop)
        case .tracks(let title, let tracks):
            TrackListPage(title: title, tracks: tracks, layout: layout, onBack: pop) { track in
                player.play(track, queue: tracks)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .scrobbling:
            ScrobblingPage(layout: layout, onBack: pop)
        case .local:
            LocalFilesPage(layout: layout, onBack: pop) { track, tracks in
                player.play(track, queue: tracks)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .home:
            HomePage(layout: layout, onBack: pop) { track, queue in
                player.play(track, queue: queue)
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying)
            }
        case .stats:
            StatsPage(layout: layout, onBack: pop)
        case .placeholder(let title, let message):
            PlaceholderPage(title: title, message: message, layout: layout, onBack: pop)
        }
    }

    // MARK: - Gestures

    private var navigationGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dx) > abs(dy) {
                    guard abs(dx) > 40 else { return }
                    move(column: dx < 0 ? 1 : -1)
                } else {
                    guard abs(dy) > 30 else { return }
                    move(row: dy < 0 ? 1 : -1)
                }
            }
    }

    private var dismissGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                if value.translation.width > 70 || value.translation.height > 120 {
                    pop()
                }
            }
    }

    // MARK: - Actions

    private func select(column index: Int) {
        guard index != column else {
            listOpen = true
            Sounds.shared.play(.tick)
            return
        }
        column = index
        row = 0
        listOpen = true
        Sounds.shared.play(.tick)
    }

    private func move(column delta: Int) {
        let count = columns.count
        guard count > 0 else { return }
        column = (column + delta + count) % count
        row = 0
        Sounds.shared.play(.tick)
    }

    private func move(row delta: Int) {
        guard !current.items.isEmpty else { return }
        if !listOpen {
            listOpen = true
            row = 0
        } else if delta > 0 {
            if row < current.items.count - 1 {
                row += 1
            } else {
                listOpen = false
            }
        } else {
            if row > 0 {
                row -= 1
            } else {
                listOpen = false
            }
        }
        Sounds.shared.play(.tick)
    }

    private func open(index: Int) {
        guard current.items.indices.contains(index) else { return }
        let item = current.items[index]
        row = index
        Sounds.shared.play(.confirm)

        switch item.action {
        case .search:
            routes.append(.search)
        case .liked(let title):
            routes.append(.liked(title))
        case .nowPlaying:
            routes.append(.nowPlaying)
        case .radio:
            if player.current == nil {
                routes.append(.placeholder("Radio",
                                           "Play a track first, then Radio builds a station from it."))
            } else {
                player.startRadio()
                routes.append(.nowPlaying)
            }
        case .toggleSound:
            Sounds.shared.enabled.toggle()
            soundsOn = Sounds.shared.enabled
        case .track(let track):
            player.play(track, queue: media.downloads)
            routes.append(.nowPlaying)
        case .account:
            routes.append(.account)
        case .accountLiked:
            routes.append(.accountLiked)
        case .appearance:
            routes.append(.appearance)
        case .history:
            routes.append(.history)
        case .playlists:
            routes.append(.playlists)
        case .playlist(let id):
            routes.append(.playlist(id))
        case .albums:
            routes.append(.albums)
        case .artists:
            routes.append(.artists)
        case .playback:
            routes.append(.playback)
        case .tracks(let title, let tracks):
            routes.append(.tracks(title, tracks))
        case .scrobbling:
            routes.append(.scrobbling)
        case .local:
            routes.append(.local)
        case .home:
            routes.append(.home)
        case .stats:
            routes.append(.stats)
        case .placeholder(let title, let message):
            routes.append(.placeholder(title, message))
        }
    }

    private func showOptions(index: Int) {
        guard current.items.indices.contains(index) else { return }
        row = index
        optionItem = current.items[index]
        Sounds.shared.play(.tick)
    }

    private func pop() {
        guard !routes.isEmpty else { return }
        Sounds.shared.play(.back)
        routes.removeLast()
    }

    private func wake() {
        lastActivity = Date()
        if idle {
            idle = false
        }
    }
}
