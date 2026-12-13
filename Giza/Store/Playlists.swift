import Combine
import Foundation

struct Playlist: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var tracks: [Track] = []
    var coverData: Data? = nil
}

/// Local playlists, stored as one JSON file.
final class Playlists: ObservableObject {
    static let shared = Playlists()

    @Published private(set) var items: [Playlist] = []

    private let url: URL

    private init() {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory,
                                                 in: .userDomainMask,
                                                 appropriateFor: nil,
                                                 create: true))
            ?? FileManager.default.temporaryDirectory
        url = base.appendingPathComponent("playlists.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Playlist].self, from: data) {
            items = decoded
        }
    }

    @discardableResult
    func create(_ name: String) -> Playlist {
        let playlist = Playlist(name: name.isEmpty ? "Playlist" : name)
        items.append(playlist)
        save()
        return playlist
    }

    func add(_ track: Track, to playlistID: UUID) {
        guard let index = items.firstIndex(where: { $0.id == playlistID }) else { return }
        guard !items[index].tracks.contains(where: { $0.id == track.id }) else { return }
        items[index].tracks.append(track)
        save()
    }

    func remove(_ track: Track, from playlistID: UUID) {
        guard let index = items.firstIndex(where: { $0.id == playlistID }) else { return }
        items[index].tracks.removeAll { $0.id == track.id }
        save()
    }

    func rename(_ playlistID: UUID, to name: String) {
        guard let index = items.firstIndex(where: { $0.id == playlistID }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        items[index].name = trimmed.isEmpty ? items[index].name : trimmed
        save()
    }

    func setCover(_ playlistID: UUID, data: Data?) {
        guard let index = items.firstIndex(where: { $0.id == playlistID }) else { return }
        items[index].coverData = data
        save()
    }

    func moveTrack(_ playlistID: UUID, from: Int, to: Int) {
        guard let index = items.firstIndex(where: { $0.id == playlistID }),
              items[index].tracks.indices.contains(from) else { return }
        let track = items[index].tracks.remove(at: from)
        let clamped = max(0, min(to, items[index].tracks.count))
        items[index].tracks.insert(track, at: clamped)
        save()
    }

    func delete(_ playlistID: UUID) {
        items.removeAll { $0.id == playlistID }
        save()
    }

    func playlist(id: UUID) -> Playlist? {
        items.first { $0.id == id }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
