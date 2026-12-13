import Foundation

/// Local recommendations, used before the network has anything to say.
/// Favourites weigh most, recent plays decay with position, and artists you
/// return to get a small boost.
enum Recommendations {
    static func forYou(favourites: [Track], history: [Track], plays: [String: Int], limit: Int = 20) -> [Track] {
        var tracks: [String: Track] = [:]
        var scores: [String: Double] = [:]

        for (index, track) in favourites.enumerated() {
            tracks[track.id] = track
            scores[track.id, default: 0] += 4
            scores[track.id, default: 0] += max(0, 1.5 - Double(index) * 0.05)
        }

        for (index, track) in history.enumerated() {
            tracks[track.id] = track
            scores[track.id, default: 0] += max(0, 3 - Double(index) * 0.07)
        }

        // Repeat listens are the strongest signal after a like.
        for (id, track) in tracks {
            let count = Double(plays[track.id] ?? 0)
            if count > 0 {
                scores[id, default: 0] += log(1 + count) * 2.5
            }
        }

        var artistWeight: [String: Double] = [:]
        for track in favourites {
            artistWeight[track.artist, default: 0] += 1
        }
        for track in history {
            artistWeight[track.artist, default: 0] += 0.5
        }

        for (id, track) in tracks {
            scores[id, default: 0] += (artistWeight[track.artist] ?? 0) * 0.35
        }

        return scores
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .compactMap { tracks[$0.key] }
    }

    /// The artist you come back to most, for a "Because you like" radio shelf.
    static func favouriteArtist(favourites: [Track], history: [Track], plays: [String: Int]) -> String? {
        var weights: [String: Double] = [:]
        for track in favourites where !track.artist.isEmpty {
            weights[track.artist, default: 0] += 2
        }
        for track in history where !track.artist.isEmpty {
            weights[track.artist, default: 0] += 1
        }
        for (id, count) in plays {
            guard let track = (favourites + history).first(where: { $0.id == id }),
                  !track.artist.isEmpty else { continue }
            weights[track.artist, default: 0] += Double(count) * 0.5
        }
        return weights.max { $0.value < $1.value }?.key
    }
}
