@testable import Dromio
import Testing
import CarPlay
import WaitWhile

struct CarPlayPresenterTests {
    let subject = CarPlayPresenter()
    let processor = MockProcessor<CarPlayAction, CarPlayState, Void>()
    let listTemplate = MockListTemplate()

    init() {
        subject.processor = processor
        subject.listTemplate = listTemplate
    }

    @Test("present: constructs list items from state as expected, tap sends .tap to processor and calls completion")
    func present() async throws {
        let state = CarPlayState(pairs: [
            (
                URL(string: "0")!,
                .init(
                    id: "0",
                    title: "title0",
                    album: "album",
                    artist: "artist",
                    displayComposer: nil,
                    track: nil,
                    year: nil,
                    albumId: nil,
                    suffix: nil,
                    duration: nil,
                    contributors: nil
                )
            ),
            (
                URL(string: "1")!,
                .init(
                    id: "1",
                    title: "title1",
                    album: "album",
                    artist: "artist",
                    displayComposer: nil,
                    track: nil,
                    year: nil,
                    albumId: nil,
                    suffix: nil,
                    duration: nil,
                    contributors: nil
                )
            ),
        ])
        await subject.present(state)
        #expect(listTemplate.methodsCalled == ["updateSections(_:)"])
        #expect(listTemplate.sections.count == 1)
        let section = listTemplate.sections[0]
        #expect(section.items.count == 2)
        let items = try #require(section.items as? [CPListItem])
        #expect(items[0].text == "title0")
        #expect(items[0].detailText == "album — artist")
        #expect(items[1].text == "title1")
        #expect(items[1].detailText == "album — artist")
        var completionCalled = 0
        items[0].handler!(items[0], { completionCalled += 1 })
        items[1].handler!(items[1], { completionCalled += 1 })
        await #while(processor.thingsReceived.count < 2)
        #expect(processor.thingsReceived == [.tap(0), .tap(1)])
        #expect(completionCalled == 2)
    }
}
