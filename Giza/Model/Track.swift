import Foundation

struct Track: Identifiable, Equatable, Codable {
    let id: String
    var title: String
    var artist: String
    var album: String?
    var duration: Int?
    var artwork: URL?
    var localFile: String? = nil

    var durationText: String? {
        guard let duration, duration > 0 else { return nil }
        return String(format: "%d:%02d", duration / 60, duration % 60)
    }

    func artworkURL(size: Int) -> URL? {
        guard let artwork else { return nil }
        let string = artwork.absoluteString
            .replacingOccurrences(of: "w544-h544", with: "w\(size)-h\(size)")
        return URL(string: string)
    }

    var subtitle: String {
        [artist, album].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " • ")
    }
}
