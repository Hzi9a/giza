import ActivityKit
import Foundation

@available(iOS 16.2, *)
final class LiveActivityController {
    static let shared = LiveActivityController()

    private var activity: Activity<PlaybackActivityAttributes>?

    private init() {}

    func update(track: Track?, isPlaying: Bool, elapsed: Double, duration: Double) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard let track else {
            end()
            return
        }

        let state = PlaybackActivityAttributes.ContentState(
            title: track.title,
            artist: track.artist,
            isPlaying: isPlaying,
            elapsed: elapsed,
            duration: duration
        )

        if let activity {
            Task {
                await activity.update(ActivityContent(state: state, staleDate: nil))
            }
        } else {
            activity = try? Activity.request(
                attributes: PlaybackActivityAttributes(id: "giza.playback"),
                content: ActivityContent(state: state, staleDate: nil)
            )
        }
    }

    func end() {
        guard let activity else { return }
        self.activity = nil
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
