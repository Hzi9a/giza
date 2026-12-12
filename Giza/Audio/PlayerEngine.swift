import AVFoundation
import Combine
import MediaPlayer
import UIKit

final class PlayerEngine: NSObject, ObservableObject {
    static let shared = PlayerEngine()

    @Published private(set) var current: Track?
    @Published private(set) var isPlaying = false
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var queue: [Track] = []
    @Published private(set) var index = 0
    @Published private(set) var loading = false
    @Published var message: String?
    /// Hue of the playing cover, used to tint the wave and the player chrome.
    @Published private(set) var coverHue: Double?

    private let player = AVPlayer()
    private var ticker: Any?
    private var artworkImage: UIImage?
    private var artworkTrackID: String?
    private var extending = false

    override init() {
        super.init()
        configure()
    }

    private func configure() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)

        player.automaticallyWaitsToMinimizeStalling = true

        ticker = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            self?.tick(time)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(itemEnded),
            name: .AVPlayerItemDidPlayToEndTime,
            object: nil
        )

        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.resume() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.toggle() }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.advance() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.previous() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let position = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            DispatchQueue.main.async { self?.seek(to: position.positionTime) }
            return .success
        }
    }

    // MARK: - Playback

    func play(_ track: Track, queue newQueue: [Track]? = nil) {
        if let newQueue, !newQueue.isEmpty {
            queue = newQueue
            index = newQueue.firstIndex(of: track) ?? 0
        } else {
            queue = [track]
            index = 0
        }
        load(track)
    }

    func jump(to position: Int) {
        guard queue.indices.contains(position) else { return }
        index = position
        load(queue[position])
    }

    func toggle() {
        isPlaying ? pause() : resume()
    }

    func resume() {
        guard current != nil else { return }
        player.play()
        isPlaying = true
        updateNowPlaying()
    }

    func pause() {
        player.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func advance() {
        guard !queue.isEmpty else { return }
        if index + 1 < queue.count {
            index += 1
            load(queue[index])
            return
        }
        guard !extending else { return }
        extending = true
        Task { [weak self] in
            guard let self, let current = self.current else { return }
            defer { DispatchQueue.main.async { self.extending = false } }
            guard let more = try? await InnerTube.shared.radio(for: current.id),
                  !more.isEmpty else { return }
            DispatchQueue.main.async {
                let seen = Set(self.queue.map { $0.id })
                self.queue.append(contentsOf: more.filter { !seen.contains($0.id) })
                if self.index + 1 < self.queue.count {
                    self.index += 1
                    self.load(self.queue[self.index])
                }
            }
        }
    }

    func previous() {
        if elapsed > 3 {
            seek(to: 0)
            return
        }
        guard index > 0 else {
            seek(to: 0)
            return
        }
        index -= 1
        load(queue[index])
    }

    func seek(to seconds: Double) {
        let limit = duration > 0 ? duration : seconds
        let clamped = max(0, min(seconds, limit))
        player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        elapsed = clamped
        updateNowPlaying()
    }

    /// Replace the queue with YouTube Music's radio for the playing track.
    func startRadio() {
        guard let current = current else { return }
        message = "Tuning radio…"
        Task { [weak self] in
            guard let self else { return }
            do {
                let tracks = try await InnerTube.shared.radio(for: current.id)
                DispatchQueue.main.async {
                    guard !tracks.isEmpty else {
                        self.message = "No radio for this track"
                        return
                    }
                    self.message = nil
                    self.queue = tracks
                    self.index = 0
                    self.load(tracks[0])
                }
            } catch {
                DispatchQueue.main.async { self.message = "Radio failed" }
            }
        }
    }

    private func load(_ track: Track) {
        current = track
        elapsed = 0
        duration = Double(track.duration ?? 0)
        isPlaying = false
        loading = true
        message = nil
        coverHue = nil
        artworkImage = nil
        artworkTrackID = track.id
        updateNowPlaying()
        fetchArtwork(track)

        Task { [weak self] in
            guard let self else { return }
            do {
                let url = try await MediaStore.shared.file(for: track, permanent: false)
                DispatchQueue.main.async { self.start(url: url) }
            } catch {
                DispatchQueue.main.async {
                    self.loading = false
                    self.message = "Could not play: \(error.localizedDescription)"
                }
            }
        }
    }

    private func start(url: URL) {
        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        player.play()
        isPlaying = true
        loading = false
        updateNowPlaying()
        prefetchNext()
    }

    private func prefetchNext() {
        let next = index + 1
        guard queue.indices.contains(next) else { return }
        let track = queue[next]
        Task { _ = try? await MediaStore.shared.file(for: track, permanent: false) }
    }

    // MARK: - Now Playing

    private func tick(_ time: CMTime) {
        let seconds = time.seconds
        if seconds.isFinite {
            elapsed = max(0, seconds)
        }
        if let item = player.currentItem {
            let total = item.duration.seconds
            if total.isFinite && total > 0 {
                duration = total
            }
        }
    }

    @objc private func itemEnded() {
        DispatchQueue.main.async { self.advance() }
    }

    private func updateNowPlaying() {
        guard let track = current else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        if let album = track.album, !album.isEmpty {
            info[MPMediaItemPropertyAlbumTitle] = album
        }
        if let image = artworkImage {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func fetchArtwork(_ track: Track) {
        guard let url = track.artworkURL(size: 600) else { return }
        Task { [weak self] in
            guard let result = try? await URLSession.shared.data(from: url),
                  let image = UIImage(data: result.0) else { return }
            let hue = image.dominantHue()
            DispatchQueue.main.async {
                guard let self, self.artworkTrackID == track.id else { return }
                self.artworkImage = image
                self.coverHue = hue
                self.updateNowPlaying()
            }
        }
    }
}
