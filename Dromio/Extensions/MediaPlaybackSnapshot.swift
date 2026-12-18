import NowPlaying
import Foundation

/// Add convenience initializers (as static methods), to make snapshot creation shorter
/// and to remove repetition.
extension MediaPlaybackSnapshot {
    static func paused(at time: TimeInterval) -> MediaPlaybackSnapshot {
        MediaPlaybackSnapshot(
            state: .paused,
            defaultPlaybackRate: 1,
            elapsedTime: time,
            timestamp: .now
        )
    }

    static func playing(at time: TimeInterval) -> MediaPlaybackSnapshot {
        MediaPlaybackSnapshot(
            state: .playing(rate: 1),
            defaultPlaybackRate: 1,
            elapsedTime: time,
            timestamp: .now
        )
    }
}
