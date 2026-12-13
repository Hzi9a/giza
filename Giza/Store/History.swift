import Combine
import Foundation

/// Recently played, newest first, capped at 50.
final class History: ObservableObject {
    static let shared = History()

    @Published private(set) var items: [Track] = []

    private let url: URL

    private init() {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory,
                                                 in: .userDomainMask,
                                                 appropriateFor: nil,
                                                 create: true))
            ?? FileManager.default.temporaryDirectory
        url = base.appendingPathComponent("history.json")
        if let data = try? Data(contentsOf: url),
           let tracks = try? JSONDecoder().decode([Track].self, from: data) {
            items = tracks
        }
    }

    func record(_ track: Track) {
        items.removeAll { $0.id == track.id }
        items.insert(track, at: 0)
        if items.count > 50 {
            items = Array(items.prefix(50))
        }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
