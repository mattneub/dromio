@testable import Dromio
import Testing
import NowPlaying
import Foundation

struct MediaSessionManagerTests {
    let subject = MediaSessionManager()
    let player = MockMediaSessionManagerPlayer()

    init() {
        services.mediaSessionProvider = MockMediaSessionProvider()
    }

    @Test("initialize: sets up initial property values correctly")
    func initialize() {
        #expect(subject.player == nil)
        #expect(subject.mediaSession == nil)
        #expect(subject.id == "DromioPlayer")
        #expect(subject.content == nil)
        #expect(subject.playbackSnapshot == nil)
        #expect(subject.commands.count == 4)
    }

    @Test("media commands behave as expected")
    func commands() async throws {
        _ = subject.commands
        subject.player = player
        do {
            try await MediaCommand.playAction?()
            #expect(player.methodsCalled == ["doPlay(updateOnly:)"])
        }
        player.methodsCalled = []
        do {
            try await MediaCommand.pauseAction?()
            #expect(player.methodsCalled == ["doPause()"])
        }
        player.methodsCalled = []
        do {
            let arg = try #require(MediaCommand.forwardInterval)
            try await MediaCommand.skipForwardAction?(arg)
            #expect(player.methodsCalled == ["skip(interval:)"])
            #expect(player.interval == 30)
        }
        player.methodsCalled = []
        do {
            let arg = try #require(MediaCommand.backwardInterval)
            try await MediaCommand.skipBackwardAction?(arg)
            #expect(player.methodsCalled == ["skip(interval:)"])
            #expect(player.interval == -30)
        }
    }

    @Test("paused: makes session, sets player, sets content, sets playback snapshot")
    func paused() async throws {
        let song = SubsonicSong(id: "id", title: "title", album: "album", artist: "artist", displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: 10, contributors: nil)
        await subject.paused(song: song, at: 5, player: player)
        #expect(subject.player === player)
        #expect(subject.mediaSession != nil)
        let session = try #require(subject.mediaSession as? MockMediaSession)
        #expect(session.methodsCalled == ["requestToBecomeApplicationPrimary()"])
        _ = try #require(subject.content as? MusicContent)
        #expect(subject.playbackSnapshot == .paused(at: 5))
        // if we give the command again, a new media session is not made
        await subject.paused(song: song, at: 5, player: player)
        #expect(subject.mediaSession === session)
    }

    @Test("playing: makes session, sets player, sets content, sets playback snapshot")
    func playing() async throws {
        let song = SubsonicSong(id: "id", title: "title", album: "album", artist: "artist", displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: 10, contributors: nil)
        await subject.playing(song: song, at: 5, player: player)
        #expect(subject.player === player)
        let session = try #require(subject.mediaSession as? MockMediaSession)
        #expect(session.methodsCalled == ["requestToBecomeApplicationPrimary()"])
        _ = try #require(subject.content as? MusicContent)
        #expect(subject.playbackSnapshot == .playing(at: 5))
        // if we give the command again, a new media session is not made
        await subject.paused(song: song, at: 5, player: player)
        #expect(subject.mediaSession === session)
    }

    @Test("disconnect: nilifies session and player")
    func disconnect() async throws {
        let song = SubsonicSong(id: "id", title: "title", album: "album", artist: "artist", displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: 10, contributors: nil)
        await subject.playing(song: song, at: 5, player: player)
        #expect(subject.player === player)
        #expect(subject.mediaSession != nil)
        subject.disconnect()
        #expect(subject.player == nil)
        #expect(subject.mediaSession == nil)
    }
}

final class MockMediaSessionProvider: MediaSessionProvider {
    override func provide<T>(representable: T) -> any MediaSessionType where T : MediaSessionRepresentable {
        return MockMediaSession()
    }
}

final class MockMediaSession: @MainActor MediaSessionType {
    typealias Representable = MediaSessionManager
    var methodsCalled = [String]()

    func requestToBecomeApplicationPrimary() async throws {
        methodsCalled.append(#function)
    }
}
