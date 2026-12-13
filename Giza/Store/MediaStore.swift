import Combine
import Foundation

/// Fetches audio to disk and serves it locally. googlevideo only answers closed
/// byte ranges, so playback always goes through a bounded download.
final class MediaStore: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static let shared = MediaStore()

    @Published private(set) var downloads: [Track] = []
    @Published private(set) var progress: [String: Double] = [:]

    private var session: URLSession!
    private var jobs: [Int: Job] = [:]
    private var pending: [Track] = []
    private var active = 0
    private let maxConcurrent = 2

    private struct Job {
        let track: Track
        let destination: URL
        let permanent: Bool
        let completion: (Result<URL, Error>) -> Void
    }

    private let downloadsFolder: URL
    private let streamsFolder: URL
    private let indexURL: URL

    override init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        downloadsFolder = base.appendingPathComponent("Downloads", isDirectory: true)
        streamsFolder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Streams", isDirectory: true)
        indexURL = base.appendingPathComponent("downloads.json")
        try? FileManager.default.createDirectory(at: downloadsFolder, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: streamsFolder, withIntermediateDirectories: true)
        super.init()
        session = URLSession(configuration: .default, delegate: self, delegateQueue: .main)
        loadIndex()
    }

    // MARK: - Public

    func isDownloaded(_ trackID: String) -> Bool {
        downloads.contains { $0.id == trackID }
    }

    func localFile(for trackID: String) -> URL? {
        for folder in [downloadsFolder, streamsFolder] {
            let url = folder.appendingPathComponent(trackID + ".m4a")
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    func file(for track: Track, permanent: Bool) async throws -> URL {
        if permanent {
            let target = downloadsFolder.appendingPathComponent(track.id + ".m4a")
            if FileManager.default.fileExists(atPath: target.path) { return target }

            let cached = streamsFolder.appendingPathComponent(track.id + ".m4a")
            if FileManager.default.fileExists(atPath: cached.path) {
                if (try? FileManager.default.copyItem(at: cached, to: target)) != nil {
                    addPermanent(track)
                    return target
                }
                return cached
            }
        } else if let existing = localFile(for: track.id) {
            return existing
        }

        let source = try await InnerTube.shared.stream(for: track.id)
        guard let direct = source.direct else {
            throw InnerTubeError.noStream("No direct audio URL")
        }
        let length = try await totalLength(source)

        let folder = permanent ? downloadsFolder : streamsFolder
        let destination = folder.appendingPathComponent(track.id + ".m4a")

        DispatchQueue.main.async { self.progress[track.id] = 0 }

        var request = URLRequest(url: direct)
        if let length, length > 0 {
            request.setValue("bytes=0-\(length - 1)", forHTTPHeaderField: "Range")
        } else {
            request.setValue("bytes=0-", forHTTPHeaderField: "Range")
        }
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")

        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<URL, Error>) in
            let task = session.downloadTask(with: request)
            task.taskDescription = track.id
            jobs[task.taskIdentifier] = Job(track: track, destination: destination, permanent: permanent) { result in
                continuation.resume(with: result)
            }
            task.resume()
        }
    }

    func download(_ track: Track) {
        downloadAll([track])
    }

    func downloadAll(_ tracks: [Track]) {
        for track in tracks where !isDownloaded(track.id)
            && progress[track.id] == nil
            && !pending.contains(where: { $0.id == track.id }) {
            pending.append(track)
        }
        pump()
    }

    private func pump() {
        while active < maxConcurrent, !pending.isEmpty {
            let track = pending.removeFirst()
            active += 1
            Task { [weak self] in
                guard let self else { return }
                _ = try? await self.file(for: track, permanent: true)
                DispatchQueue.main.async {
                    self.active -= 1
                    self.pump()
                }
            }
        }
    }

    func remove(_ track: Track) {
        let url = downloadsFolder.appendingPathComponent(track.id + ".m4a")
        try? FileManager.default.removeItem(at: url)
        downloads.removeAll { $0.id == track.id }
        saveIndex()
    }

    func clearStreamCache() {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: streamsFolder,
            includingPropertiesForKeys: nil
        )) ?? []
        for file in files {
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// Drop streamed copies older than a week so the cache cannot grow forever.
    func trimCache() {
        let cutoff = Date().addingTimeInterval(-7 * 24 * 3600)
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        let files = (try? FileManager.default.contentsOfDirectory(
            at: streamsFolder,
            includingPropertiesForKeys: keys
        )) ?? []
        for file in files {
            let values = try? file.resourceValues(forKeys: Set(keys))
            let date = values?.contentModificationDate ?? .distantPast
            if date < cutoff {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    // MARK: - Download plumbing

    private func totalLength(_ source: StreamSource) async throws -> Int? {
        if let length = source.contentLength, length > 0 { return length }
        guard let direct = source.direct else { return nil }

        var request = URLRequest(url: direct)
        request.setValue("bytes=0-1", forHTTPHeaderField: "Range")
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              let range = http.value(forHTTPHeaderField: "Content-Range"),
              let total = range.split(separator: "/").last,
              let value = Int(total) else { return nil }
        return value
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        guard let id = downloadTask.taskDescription, totalBytesExpectedToWrite > 0 else { return }
        progress[id] = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        guard let job = jobs.removeValue(forKey: downloadTask.taskIdentifier) else { return }

        let status = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 || status == 206 else {
            fail(job, error: InnerTubeError.badResponse(status))
            return
        }

        do {
            try? FileManager.default.removeItem(at: job.destination)
            try FileManager.default.moveItem(at: location, to: job.destination)
            progress[job.track.id] = nil
            if job.permanent { addPermanent(job.track) }
            job.completion(.success(job.destination))
        } catch {
            fail(job, error: error)
        }
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didCompleteWithError error: Error?) {
        guard let error,
              let job = jobs.removeValue(forKey: task.taskIdentifier) else { return }
        fail(job, error: error)
    }

    private func fail(_ job: Job, error: Error) {
        progress[job.track.id] = nil
        job.completion(.failure(error))
    }

    // MARK: - Index

    private func addPermanent(_ track: Track) {
        guard !downloads.contains(where: { $0.id == track.id }) else { return }
        downloads.insert(track, at: 0)
        saveIndex()
    }

    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexURL),
              let tracks = try? JSONDecoder().decode([Track].self, from: data) else { return }
        downloads = tracks.filter {
            FileManager.default.fileExists(
                atPath: downloadsFolder.appendingPathComponent($0.id + ".m4a").path
            )
        }
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(downloads) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}
