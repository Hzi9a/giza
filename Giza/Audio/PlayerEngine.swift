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
    @Published private(set) var sleepRemaining: TimeInterval?
    @Published private(set) var shuffleEnabled = false
    @Published private(set) var repeatMode: RepeatMode = .off
    @Published private(set) var speed: Float = 1.0
    @Published private(set) var videoActive = false
    @Published private(set) var sleepAtTrackEnd = false

    var avPlayer: AVPlayer { player }

    enum RepeatMode: String {
        case off, all, one
    }

    private let player = AVQueuePlayer()
    private var ticker: Any?
    private var artworkImage: UIImage?
    private var artworkTrackID: String?
    private var extending = false
    private var playingItem: AVPlayerItem?
    private var queuedNext: (item: AVPlayerItem, index: Int, trackID: String)?

    private var candidates: [URL] = []
    private var candidateIndex = 0
    private var statusObservation: NSKeyValueObservation?
    private var cacheAttempted = false
    private var playToken = 0
    private var sleepDeadline: Date?
    private var startedAt = Date()
    private var scrobbled = false
    private var pendingAdvance = false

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
        applyRate()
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
        clearQueuedNext()
        if sleepAtTrackEnd {
            sleepAtTrackEnd = false
            pause()
            message = "Sleep timer ended"
            return
        }
        if repeatMode == .one {
            if player.currentItem === playingItem {
                seek(to: 0)
                resume()
            } else {
                load(queue[index])
            }
            return
        }
        if index + 1 < queue.count {
            index += 1
            load(queue[index])
            return
        }
        if repeatMode == .all {
            index = 0
            load(queue[0])
            return
        }
        if extending {
            pendingAdvance = true
            return
        }
        extending = true
        Task { [weak self] in
            guard let self, let current = self.current else { return }
            let more = (try? await InnerTube.shared.radio(for: current.id)) ?? []
            DispatchQueue.main.async {
                self.extending = false
                guard !more.isEmpty else {
                    self.pendingAdvance = false
                    return
                }
                let seen = Set(self.queue.map { $0.id })
                self.queue.append(contentsOf: more.filter { !seen.contains($0.id) })
                self.pendingAdvance = false
                if self.index + 1 < self.queue.count {
                    self.index += 1
                    self.load(self.queue[self.index])
                }
            }
        }
    }

    /// Fetch radio before the queue runs dry, so the last transition is instant.
    private func prewarmQueue() {
        guard !extending, index + 1 >= queue.count, let current else { return }
        extending = true
        Task { [weak self] in
            guard let self else { return }
            let more = (try? await InnerTube.shared.radio(for: current.id)) ?? []
            DispatchQueue.main.async {
                self.extending = false
                guard !more.isEmpty else {
                    self.pendingAdvance = false
                    return
                }
                let seen = Set(self.queue.map { $0.id })
                self.queue.append(contentsOf: more.filter { !seen.contains($0.id) })
                if self.pendingAdvance {
                    self.pendingAdvance = false
                    self.advance()
                } else {
                    self.prefetchNext()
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

    func setSpeed(_ value: Float) {
        speed = value
        if isPlaying {
            applyRate()
        }
    }

    private func applyRate() {
        if speed != 1 {
            player.rate = speed
        }
    }

    func toggleVideo() {
        guard let track = current else { return }

        if videoActive {
            videoActive = false
            load(track)
            return
        }

        message = "Loading video…"
        Task { [weak self] in
            guard let self else { return }
            do {
                let source = try await InnerTube.shared.stream(for: track.id)
                guard let video = source.video else {
                    DispatchQueue.main.async { self.message = "No video for this track" }
                    return
                }
                DispatchQueue.main.async {
                    self.candidates = []
                    let item = AVPlayerItem(url: video)
                    self.install(item)
                    self.player.play()
                    self.applyRate()
                    self.videoActive = true
                    self.isPlaying = true
                    self.message = nil
                    if self.artworkImage == nil {
                        self.fetchArtwork(track)
                    }
                    self.updateNowPlaying()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        self.updateNowPlaying()
                    }
                }
            } catch {
                DispatchQueue.main.async { self.message = "Video failed" }
            }
        }
    }

    func setSleepTimer(minutes: Int?) {        guard let minutes else {
            sleepDeadline = nil
            sleepRemaining = nil
            return
        }
        let deadline = Date().addingTimeInterval(Double(minutes) * 60)
        sleepDeadline = deadline
        sleepRemaining = deadline.timeIntervalSinceNow
    }

    func setSleepAtTrackEnd(_ enabled: Bool) {
        sleepAtTrackEnd = enabled
        if enabled {
            clearQueuedNext()
        } else {
            enqueueNextIfReady()
        }
    }

    func toggleShuffle() {
        shuffleEnabled.toggle()
        guard shuffleEnabled, !queue.isEmpty, let current else { return }
        let rest = queue.filter { $0.id != current.id }.shuffled()
        queue = [current] + rest
        index = 0
        prefetchNext()
    }

    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
        if repeatMode == .one {
            clearQueuedNext()
        } else {
            prefetchNext()
        }
    }

    func playNext(_ track: Track) {
        guard !queue.isEmpty else {
            play(track)
            return
        }
        if let existing = queue.firstIndex(where: { $0.id == track.id }) {
            let item = queue.remove(at: existing)
            if existing <= index {
                index = max(0, index - 1)
            }
            queue.insert(item, at: min(index + 1, queue.count))
        } else {
            queue.insert(track, at: min(index + 1, queue.count))
        }
        prefetchNext()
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
        clearQueuedNext()
        playingItem = nil
        History.shared.record(track)
        startedAt = Date()
        scrobbled = false
        current = track
        elapsed = 0
        duration = Double(track.duration ?? 0)
        isPlaying = false
        loading = true
        message = nil
        coverHue = nil
        artworkImage = nil
        videoActive = false
        artworkTrackID = track.id
        updateNowPlaying()
        fetchArtwork(track)

        // Local import or already fetched to disk (prefetch, download or a replay).
        if let local = localURL(for: track) {
            startLocal(url: local)
            return
        }

        Task { [weak self] in
            guard let self else { return }
            do {
                let source = try await InnerTube.shared.stream(for: track.id)
                var urls: [URL] = []
                if let direct = source.direct { urls.append(direct) }
                if let hls = source.hls { urls.append(hls) }
                guard !urls.isEmpty else {
                    throw InnerTubeError.noStream("No audio URL")
                }
                DispatchQueue.main.async { self.play(urls: urls) }
            } catch {
                DispatchQueue.main.async { self.fallbackToCache(error: error) }
            }
        }
    }

    private func play(urls: [URL]) {
        candidates = urls
        candidateIndex = 0
        cacheAttempted = false
        playCandidate()
    }

    private func playCandidate() {
        guard candidates.indices.contains(candidateIndex) else {
            fallbackToCache(error: nil)
            return
        }

        let item = AVPlayerItem(url: candidates[candidateIndex])
        statusObservation = item.observe(\.status, options: [.new, .initial]) { [weak self] item, _ in
            guard item.status == .failed else { return }
            DispatchQueue.main.async { self?.nextCandidate(error: item.error) }
        }

        install(item)
        player.play()
        applyRate()
        isPlaying = true
        loading = false
        message = nil
        updateNowPlaying()
        if let current { Scrobbler.shared.nowPlaying(current) }
        prefetchNext()
        prewarmQueue()
        armWatchdog()
    }

    /// If the item never becomes playable (stalled or silently rejected), move on.
    private func armWatchdog() {
        playToken += 1
        let token = playToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 9) { [weak self] in
            guard let self, self.playToken == token else { return }
            if self.player.currentItem?.status != .readyToPlay {
                self.nextCandidate(error: nil)
            }
        }
    }

    private func nextCandidate(error: Error?) {
        playToken += 1
        statusObservation = nil
        candidateIndex += 1
        if candidateIndex < candidates.count {
            playCandidate()
        } else {
            fallbackToCache(error: error)
        }
    }

    private func fallbackToCache(error: Error?) {
        guard !cacheAttempted, let track = current else {
            loading = false
            isPlaying = false
            message = error.map { "Could not play: \($0.localizedDescription)" }
                ?? "Could not play this track"
            return
        }
        cacheAttempted = true
        message = "Buffering…"
        Task { [weak self] in
            guard let self else { return }
            do {
                let url = try await MediaStore.shared.file(for: track, permanent: false)
                DispatchQueue.main.async { self.startLocal(url: url) }
            } catch {
                DispatchQueue.main.async {
                    self.loading = false
                    self.isPlaying = false
                    self.message = "Could not play: \(error.localizedDescription)"
                }
            }
        }
    }

    private func startLocal(url: URL) {
        candidates = []
        candidateIndex = 0
        statusObservation = nil
        message = nil
        let item = AVPlayerItem(url: url)
        install(item)
        player.play()
        applyRate()
        isPlaying = true
        loading = false
        updateNowPlaying()
        if let current { Scrobbler.shared.nowPlaying(current) }
        prefetchNext()
        prewarmQueue()
    }

    private func localURL(for track: Track) -> URL? {
        if let name = track.localFile {
            let url = LocalLibrary.shared.fileURL(for: name)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return MediaStore.shared.localFile(for: track.id)
    }

    private func install(_ item: AVPlayerItem) {
        clearQueuedNext()
        player.removeAllItems()
        player.insert(item, after: nil)
        playingItem = item
    }

    private func clearQueuedNext() {
        guard let queued = queuedNext else { return }
        queuedNext = nil
        if player.currentItem !== queued.item,
           player.items().contains(where: { $0 === queued.item }) {
            player.remove(queued.item)
        }
    }

    private func upNextIndex() -> Int? {
        guard !queue.isEmpty else { return nil }
        if index + 1 < queue.count { return index + 1 }
        if repeatMode == .all { return 0 }
        return nil
    }

    private func enqueueNextIfReady() {
        guard !videoActive, repeatMode != .one, !sleepAtTrackEnd else {
            clearQueuedNext()
            return
        }
        guard let next = upNextIndex() else {
            clearQueuedNext()
            return
        }
        let track = queue[next]
        if let queued = queuedNext,
           queued.index == next, queued.trackID == track.id,
           player.items().contains(where: { $0 === queued.item }) {
            return
        }
        clearQueuedNext()
        guard let url = localURL(for: track), let last = player.items().last else { return }
        let item = AVPlayerItem(url: url)
        player.insert(item, after: last)
        queuedNext = (item, next, track.id)
    }

    private func prefetchNext() {
        guard repeatMode != .one, !sleepAtTrackEnd, let next = upNextIndex() else { return }
        let track = queue[next]
        enqueueNextIfReady()
        guard track.localFile == nil, localURL(for: track) == nil else { return }
        Task { [weak self] in
            guard (try? await MediaStore.shared.file(for: track, permanent: false)) != nil else { return }
            DispatchQueue.main.async {
                guard let self, self.upNextIndex() == next,
                      self.queue.indices.contains(next),
                      self.queue[next].id == track.id else { return }
                self.enqueueNextIfReady()
            }
        }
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
        if let deadline = sleepDeadline {
            let remaining = deadline.timeIntervalSinceNow
            if remaining <= 0 {
                pause()
                sleepDeadline = nil
                sleepRemaining = nil
                message = "Sleep timer ended"
            } else {
                sleepRemaining = remaining
            }
        }

        if !scrobbled, let track = current {
            let total = duration > 0 ? duration : Double(track.duration ?? 0)
            let threshold = total > 0 ? min(total / 2, 240) : 240
            if elapsed >= threshold {
                Scrobbler.shared.scrobble(track, startedAt: startedAt)
                scrobbled = true
            }
        }
    }

    @objc private func itemEnded(_ notification: Notification) {
        let ended = notification.object as? AVPlayerItem
        DispatchQueue.main.async { [weak self] in
            self?.handleItemEnded(ended)
        }
    }

    private func handleItemEnded(_ ended: AVPlayerItem?) {
        guard let ended, ended === playingItem else { return }
        if let queued = queuedNext,
           queue.indices.contains(queued.index),
           queue[queued.index].id == queued.trackID {
            queuedNext = nil
            playingItem = queued.item
            promote(to: queued.index)
            return
        }
        advance()
    }

    /// Queue player already moved into the preloaded item; just catch app state up.
    private func promote(to position: Int) {
        let track = queue[position]
        index = position
        History.shared.record(track)
        startedAt = Date()
        scrobbled = false
        current = track
        elapsed = 0
        duration = Double(track.duration ?? 0)
        isPlaying = true
        loading = false
        message = nil
        coverHue = nil
        artworkImage = nil
        videoActive = false
        artworkTrackID = track.id
        updateNowPlaying()
        fetchArtwork(track)
        Scrobbler.shared.nowPlaying(track)
        prefetchNext()
        prewarmQueue()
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
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
            MPNowPlayingInfoPropertyIsLiveStream: false,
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
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused

        if #available(iOS 16.2, *) {
            LiveActivityController.shared.update(track: track,
                                                 isPlaying: isPlaying,
                                                 elapsed: elapsed,
                                                 duration: duration)
        }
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
