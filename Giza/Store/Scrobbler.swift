import Foundation

/// ListenBrainz scrobbling. A user token is enough — no OAuth dance.
final class Scrobbler {
    static let shared = Scrobbler()

    private let key = "giza.listenbrainz.token"
    private let session = URLSession.shared

    var token: String {
        get { UserDefaults.standard.string(forKey: key) ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: key) }
    }

    var isEnabled: Bool { !token.isEmpty }

    func nowPlaying(_ track: Track) {
        guard isEnabled else { return }
        submit(type: "playing_now", track: track, listenedAt: nil)
    }

    func scrobble(_ track: Track, startedAt: Date) {
        guard isEnabled else { return }
        submit(type: "single", track: track, listenedAt: Int(startedAt.timeIntervalSince1970))
    }

    func validate(completion: @escaping (Bool) -> Void) {
        guard isEnabled, let url = URL(string: "https://api.listenbrainz.org/1/validate-token") else {
            completion(false)
            return
        }
        var request = URLRequest(url: url)
        request.setValue("Token \(token)", forHTTPHeaderField: "Authorization")
        session.dataTask(with: request) { data, _, _ in
            var valid = false
            if let data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                valid = json["valid"] as? Bool ?? false
            }
            DispatchQueue.main.async { completion(valid) }
        }.resume()
    }

    private func submit(type: String, track: Track, listenedAt: Int?) {
        guard let url = URL(string: "https://api.listenbrainz.org/1/submit-listens") else { return }

        var info: [String: Any] = [
            "media_player": "Giza",
            "submission_client": "Giza",
        ]
        if let duration = track.duration {
            info["duration_ms"] = duration * 1000
        }

        var metadata: [String: Any] = [
            "artist_name": track.artist.isEmpty ? "Unknown" : track.artist,
            "track_name": track.title,
            "additional_info": info,
        ]
        if let album = track.album, !album.isEmpty {
            metadata["release_name"] = album
        }

        var listen: [String: Any] = ["track_metadata": metadata]
        if let listenedAt {
            listen["listened_at"] = listenedAt
        }

        let body: [String: Any] = ["listen_type": type, "payload": [listen]]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Token \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        session.dataTask(with: request).resume()
    }
}
