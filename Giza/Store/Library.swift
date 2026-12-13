import Combine
import Foundation

final class Library: ObservableObject {
    static let shared = Library()

    @Published private(set) var favourites: [Track] = []

    private let url: URL

    private init() {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory,
                                                 in: .userDomainMask,
                                                 appropriateFor: nil,
                                                 create: true))
            ?? FileManager.default.temporaryDirectory
        url = base.appendingPathComponent("favourites.json")
        if let data = try? Data(contentsOf: url),
           let tracks = try? JSONDecoder().decode([Track].self, from: data) {
            favourites = tracks
        }
    }

    func isFavourite(_ track: Track) -> Bool {
        favourites.contains { $0.id == track.id }
    }

    func toggle(_ track: Track) {
        let wasFavourite = isFavourite(track)
        if wasFavourite {
            favourites.removeAll { $0.id == track.id }
        } else {
            favourites.insert(track, at: 0)
        }
        save()

        if AccountManager.shared.signedIn {
            Task { await InnerTube.shared.setLiked(!wasFavourite, videoID: track.id) }
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(favourites) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
