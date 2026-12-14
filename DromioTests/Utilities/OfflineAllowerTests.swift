@testable import Dromio
import Testing
import Foundation

struct OfflineAllowerTests {
    let download = MockDownload()
    let playlist = MockPlaylist()
    let subject = OfflineAllower()

    init() {
        services.download = download
        services.currentPlaylist = playlist
    }

    @Test("offline allower provides url and song where playlist and downloads intersect")
    func allows() async {
        let song = SubsonicSong(id: "1", title: "1", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil)
        playlist.list = [song]
        download.bools["1"] = true
        let result = await subject.offlineSongs()
        #expect(result.count == 1)
        #expect(result[0].0 == URL(string: "file://yoho")!)
        #expect(result[0].1 == song)
    }

    @Test("offline allower returns empty if playlist and downloads do not intersect")
    func forbids() async {
        let song = SubsonicSong(id: "1", title: "1", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil)
        playlist.list = [song]
        download.bools["2"] = true
        #expect(await subject.offlineSongs().isEmpty)
    }
}
