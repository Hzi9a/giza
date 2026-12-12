import Foundation

enum InnerTubeError: LocalizedError {
    case badResponse
    case noStream

    var errorDescription: String? {
        switch self {
        case .badResponse: return "YouTube did not answer"
        case .noStream: return "No audio stream for this track"
        }
    }
}

/// The smallest InnerTube client that works: search and radio with the YouTube
/// Music web identity, audio with the iOS identity (which still hands out plain
/// AAC URLs with no PO token and no signature cipher).
final class InnerTube {
    static let shared = InnerTube()

    private let key = "AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_qg9Wo"
    private let session: URLSession

    private let remixClient: [String: Any] = [
        "clientName": "WEB_REMIX",
        "clientVersion": "1.20250101.00.00",
        "hl": "en",
        "gl": "US",
    ]

    private let iosClient: [String: Any] = [
        "clientName": "IOS",
        "clientVersion": "20.10.4",
        "deviceMake": "Apple",
        "deviceModel": "iPhone16,2",
        "osName": "iPhone",
        "osVersion": "18.3.1.22D60",
        "hl": "en",
        "gl": "US",
    ]

    private let browserUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
        + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
    private let iosUA = "com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_1 like Mac OS X)"

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        session = URLSession(configuration: config)
    }

    func search(_ query: String) async throws -> [Track] {
        let json = try await post("search", body: [
            "context": ["client": remixClient],
            "query": query,
        ])
        return tracksFromSearch(json)
    }

    /// The RDAMVM playlist is YouTube Music's own radio for a video.
    func radio(for videoID: String) async throws -> [Track] {
        let json = try await post("next", body: [
            "context": ["client": remixClient],
            "videoId": videoID,
            "playlistId": "RDAMVM" + videoID,
        ])
        return tracksFromPlaylist(json)
    }

    func streamURL(for videoID: String) async throws -> URL {
        let json = try await post("player", body: [
            "context": ["client": iosClient],
            "videoId": videoID,
        ], userAgent: iosUA)

        guard let root = json as? [String: Any],
              let status = (root["playabilityStatus"] as? [String: Any])?["status"] as? String,
              status == "OK",
              let streaming = root["streamingData"] as? [String: Any],
              let formats = streaming["adaptiveFormats"] as? [[String: Any]] else {
            throw InnerTubeError.noStream
        }

        let audio = formats.filter {
            ($0["mimeType"] as? String)?.contains("audio/mp4") == true
        }
        guard let best = audio.max(by: { ($0["bitrate"] as? Int ?? 0) < ($1["bitrate"] as? Int ?? 0) }),
              let raw = best["url"] as? String,
              let url = URL(string: raw) else {
            throw InnerTubeError.noStream
        }
        return url
    }

    private func post(_ endpoint: String, body: [String: Any], userAgent: String? = nil) async throws -> Any {
        guard let url = URL(string: "https://www.youtube.com/youtubei/v1/\(endpoint)?key=\(key)&prettyPrint=false") else {
            throw InnerTubeError.badResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent ?? browserUA, forHTTPHeaderField: "User-Agent")
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw InnerTubeError.badResponse
        }
        return try JSONSerialization.jsonObject(with: data)
    }

    // MARK: - Parsing

    private func tracksFromSearch(_ json: Any) -> [Track] {
        var raw: [Any] = []
        findAll("musicResponsiveListItemRenderer", in: json, into: &raw)
        return raw.compactMap { element in
            guard let dict = element as? [String: Any],
                  let id = videoID(in: dict),
                  let columns = (dict["flexColumns"] as? [[String: Any]])?.map(columnText),
                  let title = columns.first, !title.isEmpty else { return nil }
            let meta = columns.count > 1 ? columns[1] : ""
            let parsed = Self.parseMeta(meta)
            return Track(id: id, title: title, artist: parsed.artist, album: parsed.album,
                         duration: parsed.duration, artwork: artURL(dict))
        }
    }

    private func tracksFromPlaylist(_ json: Any) -> [Track] {
        var raw: [Any] = []
        findAll("playlistPanelVideoRenderer", in: json, into: &raw)
        return raw.compactMap { element in
            guard let dict = element as? [String: Any],
                  let id = dict["videoId"] as? String else { return nil }
            let title = runsText(dict["title"])
            guard !title.isEmpty else { return nil }
            let parsed = Self.parseMeta(runsText(dict["longBylineText"]))
            let duration = parsed.duration ?? Self.seconds(runsText(dict["lengthText"]))
            let thumbs = ((dict["thumbnail"] as? [String: Any])?["thumbnails"] as? [[String: Any]]) ?? []
            return Track(id: id, title: title, artist: parsed.artist, album: parsed.album,
                         duration: duration, artwork: biggest(thumbs))
        }
    }

    private func findAll(_ key: String, in object: Any, into result: inout [Any]) {
        if let dict = object as? [String: Any] {
            for (name, value) in dict {
                if name == key { result.append(value) }
                findAll(key, in: value, into: &result)
            }
        } else if let array = object as? [Any] {
            for value in array {
                findAll(key, in: value, into: &result)
            }
        }
    }

    private func videoID(in dict: [String: Any]) -> String? {
        if let data = dict["playlistItemData"] as? [String: Any],
           let id = data["videoId"] as? String {
            return id
        }
        var endpoints: [Any] = []
        findAll("watchEndpoint", in: dict, into: &endpoints)
        for case let endpoint as [String: Any] in endpoints {
            if let id = endpoint["videoId"] as? String { return id }
        }
        return nil
    }

    private func columnText(_ column: [String: Any]) -> String {
        guard let renderer = column["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any],
              let text = renderer["text"] as? [String: Any] else { return "" }
        if let runs = text["runs"] as? [[String: Any]] {
            return runs.compactMap { $0["text"] as? String }.joined()
        }
        return text["simpleText"] as? String ?? ""
    }

    private func runsText(_ any: Any?) -> String {
        guard let dict = any as? [String: Any] else { return "" }
        if let simple = dict["simpleText"] as? String { return simple }
        if let runs = dict["runs"] as? [[String: Any]] {
            return runs.compactMap { $0["text"] as? String }.joined()
        }
        return ""
    }

    private func artURL(_ dict: [String: Any]) -> URL? {
        guard let thumbnail = dict["thumbnail"] as? [String: Any],
              let renderer = thumbnail["musicThumbnailRenderer"] as? [String: Any],
              let inner = renderer["thumbnail"] as? [String: Any],
              let thumbs = inner["thumbnails"] as? [[String: Any]] else { return nil }
        return biggest(thumbs)
    }

    private func biggest(_ thumbs: [[String: Any]]) -> URL? {
        guard let last = thumbs.last, let raw = last["url"] as? String else { return nil }
        return URL(string: raw.replacingOccurrences(of: "w120-h120", with: "w544-h544"))
    }

    /// "Artist • Album • 4:54" or "Artist • Album • 1992".
    static func parseMeta(_ text: String) -> (artist: String, album: String?, duration: Int?) {
        var parts = text.components(separatedBy: " • ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var duration: Int?
        if let last = parts.last {
            if let seconds = seconds(last) {
                duration = seconds
                parts.removeLast()
            } else if Int(last) != nil {
                parts.removeLast()
            }
        }

        return (parts.first ?? "", parts.count > 1 ? parts[1] : nil, duration)
    }

    static func seconds(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard parts.count == 2 || parts.count == 3,
              parts.allSatisfy({ Int($0) != nil }) else { return nil }
        var total = 0
        for part in parts {
            total = total * 60 + (Int(part) ?? 0)
        }
        return total
    }
}
