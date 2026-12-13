import Foundation

enum InnerTubeError: LocalizedError {
    case badResponse(Int)
    case noStream(String)

    var errorDescription: String? {
        switch self {
        case .badResponse(let code): return "YouTube answered \(code)"
        case .noStream(let reason): return reason.isEmpty ? "No audio stream" : reason
        }
    }
}


// MARK: - Home

struct HomeTile: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let artwork: URL?
    let browseId: String
}

struct HomeShelf: Identifiable, Equatable {
    let title: String
    let tiles: [HomeTile]

    var id: String { title }
}

struct StreamSource {
    let direct: URL?
    let hls: URL?
    let video: URL?
    let contentLength: Int?
}

/// InnerTube client: search/radio with the YouTube Music web identity, audio with
/// the visionOS identity (the only one that hands out full-range URLs right now).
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

    private let webClient: [String: Any] = [
        "clientName": "WEB",
        "clientVersion": "2.20250101.00.00",
        "hl": "en",
        "gl": "US",
    ]

    private let visionosClient: [String: Any] = [
        "clientName": "VISIONOS",
        "clientVersion": "1.02",
        "deviceMake": "Apple",
        "deviceModel": "RealityDevice17,1",
        "osName": "visionOS",
        "osVersion": "26.5.23O471",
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
    private let visionosUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) "
        + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"
    private let iosUA = "com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_1 like Mac OS X)"

    private var cachedVisitor: String?

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 60
        session = URLSession(configuration: config)
    }

    // MARK: - Endpoints

    func search(_ query: String, filter: SearchFilter) async throws -> (tracks: [Track], entries: [HomeTile]) {
        var body: [String: Any] = [
            "context": context,
            "query": query,
        ]
        if let params = filter.params {
            body["params"] = params
        }

        let json = try await post("search", body: body, authorized: true)
        if filter == .songs || filter == .videos {
            return (tracksFromSearch(json), [])
        }
        return ([], entriesFromSearch(json))
    }

    private func entriesFromSearch(_ json: Any) -> [HomeTile] {
        var raw: [Any] = []
        findAll("musicResponsiveListItemRenderer", in: json, into: &raw)

        return raw.compactMap { element in
            guard let dict = element as? [String: Any] else { return nil }

            var browseId: String?
            if let navigation = dict["navigationEndpoint"] as? [String: Any],
               let browse = navigation["browseEndpoint"] as? [String: Any] {
                browseId = browse["browseId"] as? String
            }
            if browseId == nil {
                var endpoints: [Any] = []
                findAll("browseEndpoint", in: dict, into: &endpoints)
                for case let endpoint as [String: Any] in endpoints {
                    if let id = endpoint["browseId"] as? String {
                        browseId = id
                        break
                    }
                }
            }

            guard let browseId, !browseId.isEmpty else { return nil }

            let columns = (dict["flexColumns"] as? [[String: Any]])?.map(columnText) ?? []
            guard let title = columns.first, !title.isEmpty else { return nil }
            let subtitle = columns.count > 1 ? columns[1] : ""

            return HomeTile(id: browseId, title: title, subtitle: subtitle,
                            artwork: artURL(dict), browseId: browseId)
        }
    }

    /// The RDAMVM playlist is YouTube Music's own radio for a video.
    func radio(for videoID: String) async throws -> [Track] {
        let json = try await post("next", body: [
            "context": context,
            "videoId": videoID,
            "playlistId": "RDAMVM" + videoID,
        ], authorized: true)
        return tracksFromPlaylist(json)
    }

    func likedMusic() async throws -> [Track] {
        let json = try await post("browse", body: [
            "context": context,
            "browseId": "VLLM",
        ], authorized: true)
        return tracksFromSearch(json)
    }

    func home() async throws -> [HomeShelf] {
        let json = try await post("browse", body: [
            "context": context,
            "browseId": "FEmusic_home",
        ], authorized: true)
        return shelves(from: json)
    }

    func browseTracks(_ browseId: String) async throws -> [Track] {
        let json = try await post("browse", body: [
            "context": context,
            "browseId": browseId,
        ], authorized: true)
        return tracksFromSearch(json)
    }

    private func shelves(from json: Any) -> [HomeShelf] {
        var raw: [Any] = []
        findAll("musicCarouselShelfRenderer", in: json, into: &raw)

        var result: [HomeShelf] = []
        var seen = Set<String>()

        for element in raw {
            guard let dict = element as? [String: Any] else { continue }
            let title = shelfTitle(dict)
            var tileValues: [Any] = []
            findAll("musicTwoRowItemRenderer", in: dict, into: &tileValues)
            let tiles = tileValues.compactMap(homeTile)
            guard !tiles.isEmpty, seen.insert(title).inserted else { continue }
            result.append(HomeShelf(title: title, tiles: Array(tiles.prefix(12))))
        }
        return result
    }

    private func shelfTitle(_ shelf: [String: Any]) -> String {
        guard let header = shelf["header"] as? [String: Any],
              let basic = header["musicCarouselShelfBasicHeaderRenderer"] as? [String: Any] else {
            return "Browse"
        }
        let title = runsText(basic["title"])
        return title.isEmpty ? "Browse" : title
    }

    private func homeTile(_ element: Any) -> HomeTile? {
        guard let dict = element as? [String: Any],
              let navigation = dict["navigationEndpoint"] as? [String: Any],
              let browse = navigation["browseEndpoint"] as? [String: Any],
              let browseId = browse["browseId"] as? String else { return nil }

        let title = runsText(dict["title"])
        guard !title.isEmpty else { return nil }

        let subtitle = runsText(dict["subtitle"])
        var artwork: URL?
        if let renderer = dict["thumbnailRenderer"] as? [String: Any],
           let thumb = renderer["musicThumbnailRenderer"] as? [String: Any],
           let inner = thumb["thumbnail"] as? [String: Any],
           let list = inner["thumbnails"] as? [[String: Any]],
           let raw = list.last?["url"] as? String {
            artwork = URL(string: raw)
        }

        return HomeTile(id: browseId, title: title, subtitle: subtitle, artwork: artwork, browseId: browseId)
    }

    func stream(for videoID: String) async throws -> StreamSource {
        let visitor = await visitorData()
        var client = visionosClient
        if let visitor { client["visitorData"] = visitor }

        let headers: [String: String] = [
            "X-Goog-Visitor-Id": visitor ?? "",
            "X-Youtube-Client-Name": "101",
            "X-Youtube-Client-Version": "1.02",
            "Origin": "https://www.youtube.com",
            "Referer": "https://www.youtube.com/",
        ]

        do {
            let json = try await post("player", body: [
                "context": ["client": client],
                "videoId": videoID,
            ], userAgent: visionosUA, extraHeaders: headers)
            return try parseStream(json)
        } catch {
            let json = try await post("player", body: [
                "context": ["client": iosClient],
                "videoId": videoID,
            ], userAgent: iosUA)
            return try parseStream(json)
        }
    }

    private func parseStream(_ json: Any) throws -> StreamSource {
        guard let root = json as? [String: Any] else {
            throw InnerTubeError.noStream("Bad player response")
        }

        if let status = root["playabilityStatus"] as? [String: Any],
           let state = status["status"] as? String, state != "OK" {
            throw InnerTubeError.noStream(status["reason"] as? String ?? state)
        }

        guard let streaming = root["streamingData"] as? [String: Any] else {
            throw InnerTubeError.noStream("No streaming data")
        }

        let hls = (streaming["hlsManifestUrl"] as? String).flatMap { URL(string: $0) }
        let formats = streaming["adaptiveFormats"] as? [[String: Any]] ?? []
        let audio = formats.filter {
            ($0["mimeType"] as? String)?.contains("audio/mp4") == true
        }
        let best = audio.max { ($0["bitrate"] as? Int ?? 0) < ($1["bitrate"] as? Int ?? 0) }

        let direct = (best?["url"] as? String).flatMap { URL(string: $0) }

        let videos = formats.filter {
            ($0["mimeType"] as? String)?.contains("video/mp4") == true
        }
        let playableVideo = videos
            .filter { (($0["height"] as? Int) ?? 0) <= 720 }
            .max { ($0["bitrate"] as? Int ?? 0) < ($1["bitrate"] as? Int ?? 0) }
            ?? videos.min { (($0["height"] as? Int) ?? 9999) < (($1["height"] as? Int) ?? 9999) }
        let video = (playableVideo?["url"] as? String).flatMap { URL(string: $0) }

        guard direct != nil || hls != nil else {
            throw InnerTubeError.noStream("No AAC audio")
        }

        var length: Int?
        if let number = best?["contentLength"] as? Int {
            length = number
        } else if let text = best?["contentLength"] as? String {
            length = Int(text)
        }

        return StreamSource(direct: direct, hls: hls, video: video, contentLength: length)
    }

    func setLiked(_ liked: Bool, videoID: String) async {
        _ = try? await post(liked ? "like/like" : "like/removelike",
                            body: [
                                "context": context,
                                "target": ["videoId": videoID],
                            ],
                            authorized: true)
    }

    // MARK: - Visitor

    private func visitorData() async -> String? {
        if let stored = AccountManager.shared.visitorData, !stored.isEmpty { return stored }
        if let cached = cachedVisitor { return cached }
        _ = try? await post("guide", body: ["context": ["client": webClient]])
        if let stored = AccountManager.shared.visitorData {
            cachedVisitor = stored
            return stored
        }
        return nil
    }

    // MARK: - Transport

    private var context: [String: Any] {
        var client = remixClient
        if let visitor = AccountManager.shared.visitorData {
            client["visitorData"] = visitor
        }
        return ["client": client]
    }

    private func post(_ endpoint: String,
                      body: [String: Any],
                      userAgent: String? = nil,
                      authorized: Bool = false,
                      extraHeaders: [String: String] = [:]) async throws -> Any {
        guard let url = URL(string: "https://www.youtube.com/youtubei/v1/\(endpoint)?key=\(key)&prettyPrint=false") else {
            throw InnerTubeError.badResponse(0)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent ?? browserUA, forHTTPHeaderField: "User-Agent")
        request.setValue("en", forHTTPHeaderField: "Accept-Language")

        for (name, value) in extraHeaders {
            request.setValue(value, forHTTPHeaderField: name)
        }

        if authorized, let account = AccountManager.shared.authHeaders {
            for (name, value) in account {
                request.setValue(value, forHTTPHeaderField: name)
            }
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            throw InnerTubeError.badResponse(status)
        }

        let json = try JSONSerialization.jsonObject(with: data)
        if let root = json as? [String: Any],
           let context = root["responseContext"] as? [String: Any],
           let visitor = context["visitorData"] as? String {
            AccountManager.shared.recordVisitor(visitor)
        }
        return json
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
