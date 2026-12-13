import Foundation

struct XMBItem: Identifiable, Equatable {
    enum Action: Equatable {
        case search
        case liked(String)
        case radio
        case nowPlaying
        case toggleSound
        case track(Track)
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

    var id: String { title }
    var title: String
    var subtitle: String? = nil
    var symbol: String? = nil
    var artwork: URL? = nil
    var track: Track? = nil
    var action: Action = .placeholder("", nil)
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
        case .library: return "rectangle.stack.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .together: return "person.2.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct XMBColumn: Identifiable {
    let id: ColumnID
    var items: [XMBItem]
}
