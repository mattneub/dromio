@testable import Dromio
import Testing
import Foundation
import WaitWhile

struct CarPlayProcessorTests {
    let subject = CarPlayProcessor()
    let coordinator = MockCarPlayCoordinator()
    let presenter = MockReceiverPresenter<Void, CarPlayState>()
    let allower = MockOfflineAllower()
    let player = MockPlayer()

    init() {
        subject.coordinator = coordinator
        subject.presenter = presenter
        services.offlineAllower = allower
        services.player = player
    }

    @Test("receive initial: fetches offline songs, presents")
    func initial() async throws {
        allower.listToReturn = [(URL(string: "howdy")!, .init(id: "id", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil))]
        await subject.receive(.initial)
        #expect(allower.methodsCalled == ["offlineSongs()"])
        let pairs = presenter.statesPresented[0].pairs
        #expect(pairs.count == 1)
        #expect(pairs[0].0 == URL(string: "howdy")!)
        #expect(pairs[0].1.id == "id")
        #expect(coordinator.methodsCalled.isEmpty)
    }

    @Test("receive initial: if player is playing, also tells coordinator to push")
    func initialPlaying() async throws {
        allower.listToReturn = [(URL(string: "howdy")!, .init(id: "id", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil))]
        player.playerStatePublisher = .playing // *
        await subject.receive(.initial)
        #expect(allower.methodsCalled == ["offlineSongs()"])
        let pairs = presenter.statesPresented[0].pairs
        #expect(pairs.count == 1)
        #expect(pairs[0].0 == URL(string: "howdy")!)
        #expect(pairs[0].1.id == "id")
        #expect(coordinator.methodsCalled == ["pushNowPlaying()"]) // *
    }

    @Test("receive tap: gets pair at index, plays; calls playNext for subsequent pairs")
    func tap() async throws {
        subject.state.pairs = [
            (URL(string: "howdy0")!, .init(id: "0", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil)),
            (URL(string: "howdy1")!, .init(id: "1", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil)),
            (URL(string: "howdy2")!, .init(id: "2", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil)),
            (URL(string: "howdy3")!, .init(id: "3", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil)),
        ]
        await subject.receive(.tap(1))
        #expect(player.methodsCalled == ["play(url:song:)", "playNext(url:song:)", "playNext(url:song:)"])
        #expect(player.urls == subject.state.pairs[1...].map {$0.0})
        #expect(player.songs == subject.state.pairs[1...].map {$0.1})
    }

    @Test("post currentPlaylistChanged: just like receive initial")
    func post() async {
        allower.listToReturn = [(URL(string: "howdy")!, .init(id: "id", title: "title", album: nil, artist: nil, displayComposer: nil, track: nil, year: nil, albumId: nil, suffix: nil, duration: nil, contributors: nil))]
        let name = Notification.Name.currentPlaylistChanged
        Task {
            NotificationCenter.default.post(name: name, object: nil)
        }
        await #while(presenter.statesPresented.isEmpty)
        #expect(allower.methodsCalled == ["offlineSongs()"])
        let pairs = presenter.statesPresented[0].pairs
        #expect(pairs.count == 1)
        #expect(pairs[0].0 == URL(string: "howdy")!)
        #expect(pairs[0].1.id == "id")
        #expect(coordinator.methodsCalled.isEmpty)
    }
}
