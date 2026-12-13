import Combine
import Foundation

/// Audio imported from Files, copied into the app's Documents.
final class LocalLibrary: ObservableObject {
    static let shared = LocalLibrary()

    @Published private(set) var tracks: [Track] = []

    private let folder: URL
    private let indexURL: URL

    private init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = documents.appendingPathComponent("LocalFiles", isDirectory: true)
        indexURL = documents.appendingPathComponent("local-files.json")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) {
            tracks = decoded.filter { FileManager.default.fileExists(atPath: folder.appendingPathComponent($0.localFile ?? "").path) }
        }
    }

    func fileURL(for name: String) -> URL {
        folder.appendingPathComponent(name)
    }

    func importFiles(_ urls: [URL]) {
        for url in urls {
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }

            let name = "\(UUID().uuidString.prefix(8))-\(url.lastPathComponent)"
            let destination = folder.appendingPathComponent(name)
            guard (try? FileManager.default.copyItem(at: url, to: destination)) != nil else { continue }

            let title = url.deletingPathExtension().lastPathComponent
            tracks.append(
                Track(id: "local-" + UUID().uuidString,
                      title: title,
                      artist: "Local file",
                      album: nil,
                      duration: nil,
                      artwork: nil,
                      localFile: name)
            )
        }
        save()
    }

    func remove(_ track: Track) {
        if let name = track.localFile {
            try? FileManager.default.removeItem(at: fileURL(for: name))
        }
        tracks.removeAll { $0.id == track.id }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(tracks) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}
