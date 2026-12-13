import ActivityKit
import Foundation

struct PlaybackActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var artist: String
        var isPlaying: Bool
        var elapsed: Double
        var duration: Double
    }

    var id: String
}
