@testable import Dromio
import Foundation
import NowPlaying

final class MockMediaSessionManager: MediaSessionManagerType {
    var methodsCalled = [String]()
    var interval: TimeInterval?
    var player: any MediaSessionManagerPlayerType?
    var song: SubsonicSong?

    func disconnect() {
        methodsCalled.append(#function)
    }

    func paused(song: SubsonicSong, at time: TimeInterval, player: any MediaSessionManagerPlayerType) async {
        self.song = song
        self.interval = time
        self.player = player
        methodsCalled.append(#function)
    }

    func playing(song: SubsonicSong, at time: TimeInterval, player: any MediaSessionManagerPlayerType) async {
        self.song = song
        self.interval = time
        self.player = player
        methodsCalled.append(#function)
    }

}
