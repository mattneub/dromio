@testable import Dromio
import Testing
import Foundation
import NowPlaying

final class SubsonicSongTests {
    @Test("content: forms MusicContent object correctly")
    func content() {
        let subject = SubsonicSong(
            id: "id",
            title: "title",
            album: "album",
            artist: "artist",
            displayComposer: "composer",
            track: nil,
            year: nil,
            albumId: nil,
            suffix: nil,
            duration: 30,
            contributors: nil
        )
        let result = subject.content
        #expect(result.id == "id")
        #expect(result.songTitle == "title")
        #expect(result.artistName == "artist")
        #expect(result.albumName == "album")
        #expect(result.type == .audio)
        if case let .finite(time) = result.duration {
            #expect(time == 30.0)
        } else {
            Issue.record("duration not finite", severity: .error)
        }
        #expect(result.artwork == nil)
    }

    @Test("content: missing values are handled sanely")
    func contentMissingValues() {
        let subject = SubsonicSong(
            id: "id",
            title: "title",
            album: nil,
            artist: nil,
            displayComposer: nil,
            track: nil,
            year: nil,
            albumId: nil,
            suffix: nil,
            duration: nil,
            contributors: nil
        )
        let result = subject.content
        #expect(result.id == "id")
        #expect(result.songTitle == "title")
        #expect(result.artistName == "")
        #expect(result.albumName == "")
        #expect(result.type == .audio)
        if case let .finite(time) = result.duration {
            #expect(time == 0.0)
        } else {
            Issue.record("duration not finite", severity: .error)
        }
        #expect(result.artwork == nil)
    }
}

