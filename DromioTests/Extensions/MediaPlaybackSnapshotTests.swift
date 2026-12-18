import Foundation
@testable import Dromio
import Testing
import NowPlaying

struct MediaPlaybackSnapshotTests {
    @Test("paused: constructs the snapshot correctly")
    func paused() {
        let expected = MediaPlaybackSnapshot(
            state: .paused,
            defaultPlaybackRate: 1,
            elapsedTime: 10,
            timestamp: .now
        )
        let result = MediaPlaybackSnapshot.paused(at: 10)
        #expect(result == expected)
    }

    @Test("playing: constructs the snapshot correctly")
    func playing() {
        let expected = MediaPlaybackSnapshot(
            state: .playing(rate: 1),
            defaultPlaybackRate: 1,
            elapsedTime: 10,
            timestamp: .now
        )
        let result = MediaPlaybackSnapshot.playing(at: 10)
        #expect(result == expected)
    }

}
