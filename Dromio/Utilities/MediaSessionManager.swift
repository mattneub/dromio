import Foundation
import NowPlaying

/// Protocol describing the Player as seen by the media session manager.
protocol MediaSessionManagerPlayerType: AnyObject {
    func doPlay(updateOnly: Bool) async
    func doPause() async
    func skip(interval: TimeInterval) async
}

/// Protocol describing the public face of the media session manager.
protocol MediaSessionManagerType {
    /// Drop the session and player. We are not using the Now Playing Center at all.
    func disconnect()

    /// The song is paused at the given time.
    func paused(song: SubsonicSong, at: TimeInterval, player: any MediaSessionManagerPlayerType) async

    /// The song is playing at the given time.
    func playing(song: SubsonicSong, at: TimeInterval, player: any MediaSessionManagerPlayerType) async
}

/// Class that operates as a servant of the Player, andshields the Player
/// from having to know anything about how the Now Playing Info
/// center works. Also allows us to mock this functionality.
@Observable
final class MediaSessionManager: MediaSessionManagerType, @MainActor MediaSessionRepresentable {
    /// The player, as seen by the manager.
    weak var player: any MediaSessionManagerPlayerType?

    /// Session object. Setting this and asking it to become primary makes us the "owner" of the
    /// now playing info center. It observes us because we are MediaSessionRepresentable.
    /// Typed as a protocol so we can mock it.
    var mediaSession: any MediaSessionType?

    /// Identifier for media session to observe.
    let id = "DromioPlayer"

    /// Now playing content for media session to observe. We use MusicContent.
    var content: any MediaContentRepresentable?

    /// Playback state for media session to observe.
    var playbackSnapshot: MediaPlaybackSnapshot?

    /// Commands to be represented by remove command center by way of media session.
    /// We use our inject commands here, so we can test the action closures.
    var commands: [MediaCommand] {[
        .doPlay { await self.player?.doPlay(updateOnly: false) },
        .doPause { await self.player?.doPause() },
        .doSkipForward(forwardInterval: 30) { interval in await self.player?.skip(interval: interval) },
        .doSkipBackward(backwardInterval: 30) { interval in await self.player?.skip(interval: -interval) },
    ]}

    /// Make sure we have a player and a media session and that the session is primary.
    private func ensure(player: any MediaSessionManagerPlayerType) async {
        self.player = player
        if mediaSession == nil {
            mediaSession = services.mediaSessionProvider.provide(representable: self)
            try? await mediaSession?.requestToBecomeApplicationPrimary()
        }
    }

    func disconnect() {
        player = nil
        mediaSession = nil
    }

    func paused(song: SubsonicSong, at time: TimeInterval, player: any MediaSessionManagerPlayerType) async {
        await ensure(player: player)
        content = song.content
        playbackSnapshot = .paused(at: time)
    }

    func playing(song: SubsonicSong, at time: TimeInterval, player: any MediaSessionManagerPlayerType) async {
        await ensure(player: player)
        content = song.content
        playbackSnapshot = .playing(at: time)
    }
}
