import SwiftUI

struct XMBItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case entry
        case song
        case emptyState
    }

    enum Destination: Equatable {
        case songs
        case placeholder
    }

    let id = UUID()
    let title: String
    var subtitle: String? = nil
    var duration: String? = nil
    var symbol: String? = nil
    var kind: Kind = .entry
    var destination: Destination = .placeholder
}

enum ColumnID: Int, CaseIterable, Identifiable {
    case music, library, downloads, together, settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .music: return "Music"
        case .library: return "Library"
        case .downloads: return "Downloads"
        case .together: return "Together"
        case .settings: return "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .music: return "music.note"
        case .library: return "square.stack"
        case .downloads: return "arrow.down.circle"
        case .together: return "person.2"
        case .settings: return "gearshape"
        }
    }
}

struct XMBColumn: Identifiable {
    let id: ColumnID
    var items: [XMBItem]
}

/// M0.5 demo content. Replaced by InnerTube results in M1.
enum Demo {
    static let columns: [XMBColumn] = [
        XMBColumn(id: .music, items: [
            XMBItem(title: "Search", symbol: "magnifyingglass"),
            XMBItem(title: "Playlists", symbol: "music.note.list"),
            XMBItem(title: "Artists", symbol: "music.mic"),
            XMBItem(title: "Albums", symbol: "square.stack"),
            XMBItem(title: "Songs", symbol: "music.note", destination: .songs),
            XMBItem(title: "Radio", symbol: "dot.radiowaves.left.and.right"),
        ]),
        XMBColumn(id: .library, items: [
            XMBItem(title: "Recently played", symbol: "clock"),
            XMBItem(title: "Favourites", symbol: "heart"),
            XMBItem(title: "Liked songs", symbol: "hand.thumbsup"),
            XMBItem(title: "Playlists", symbol: "music.note.list"),
        ]),
        XMBColumn(id: .downloads, items: [
            XMBItem(title: "Nothing downloaded yet", subtitle: "Downloads arrive in M2",
                    symbol: "tray", kind: .emptyState),
        ]),
        XMBColumn(id: .together, items: [
            XMBItem(title: "Host a room", subtitle: "Needs the relay", symbol: "person.badge.plus"),
            XMBItem(title: "Join a room", subtitle: "Needs a room code", symbol: "arrow.right.to.line"),
        ]),
        XMBColumn(id: .settings, items: [
            XMBItem(title: "Appearance", symbol: "circle.lefthalf.filled"),
            XMBItem(title: "Playback", symbol: "play.circle"),
            XMBItem(title: "Sounds", subtitle: "On", symbol: "speaker.wave.2"),
            XMBItem(title: "About", symbol: "info.circle"),
        ]),
    ]

    static let songs: [XMBItem] = [
        XMBItem(title: "Windowlicker", subtitle: "Aphex Twin", duration: "6:07", symbol: "music.note", kind: .song),
        XMBItem(title: "Roygbiv", subtitle: "Boards of Canada", duration: "2:31", symbol: "music.note", kind: .song),
        XMBItem(title: "Xtal", subtitle: "Aphex Twin", duration: "4:52", symbol: "music.note", kind: .song),
        XMBItem(title: "Olson", subtitle: "Boards of Canada", duration: "1:31", symbol: "music.note", kind: .song),
        XMBItem(title: "Everything in Its Right Place", subtitle: "Radiohead", duration: "4:11", symbol: "music.note", kind: .song),
    ]
}
