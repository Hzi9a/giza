import Foundation

struct LyricLine: Identifiable, Equatable {
    let id = UUID()
    let time: Double
    let text: String
}

/// LRCLIB lookups with an in-memory cache. Synced lyrics when available, plain
/// text otherwise.
final class LyricsService {
    static let shared = LyricsService()

    private var cache: [String: [LyricLine]] = [:]

    func lyrics(for track: Track) async -> [LyricLine] {
        if let cached = cache[track.id] { return cached }

        var components = URLComponents(string: "https://lrclib.net/api/search")
        var items = [URLQueryItem(name: "track_name", value: track.title)]
        if !track.artist.isEmpty {
            items.append(URLQueryItem(name: "artist_name", value: track.artist))
        }
        components?.queryItems = items
        guard let url = components?.url else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Giza/0.7 (https://github.com/Hzi9a/giza)", forHTTPHeaderField: "User-Agent")

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let json = try? JSONSerialization.jsonObject(with: data),
              let results = json as? [[String: Any]] else {
            return []
        }

        for result in results {
            if let synced = result["syncedLyrics"] as? String, !synced.isEmpty {
                let lines = Self.parseLRC(synced)
                if !lines.isEmpty {
                    cache[track.id] = lines
                    return lines
                }
            }
        }

        for result in results {
            if let plain = result["plainLyrics"] as? String, !plain.isEmpty {
                let lines = plain.components(separatedBy: .newlines)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                    .map { LyricLine(time: -1, text: $0) }
                cache[track.id] = lines
                return lines
            }
        }

        cache[track.id] = []
        return []
    }

    static func parseLRC(_ text: String) -> [LyricLine] {
        var lines: [LyricLine] = []

        for raw in text.components(separatedBy: .newlines) {
            var rest = raw.trimmingCharacters(in: .whitespaces)
            while rest.hasPrefix("["), let close = rest.firstIndex(of: "]") {
                let stamp = String(rest[rest.index(after: rest.startIndex)..<close])
                rest = String(rest[rest.index(after: close)...])
                if let seconds = parseStamp(stamp) {
                    let content = rest.trimmingCharacters(in: .whitespaces)
                    if !content.isEmpty {
                        lines.append(LyricLine(time: seconds, text: content))
                    }
                }
            }
        }

        return lines.sorted { $0.time < $1.time }
    }

    private static func parseStamp(_ stamp: String) -> Double? {
        let parts = stamp.split(separator: ":")
        guard parts.count == 2,
              let minutes = Double(parts[0]),
              let seconds = Double(parts[1]) else { return nil }
        return minutes * 60 + seconds
    }
}
