@testable import Dromio
import Testing
import CarPlay
import WaitWhile

struct CarPlayCoordinatorTests {
    let subject = CarPlayCoordinator()

    @Test("buildModule: constructs the module")
    func buildModule() async throws {
        let controller = MockCarPlayInterfaceController()
        subject.buildModule(controller)
        let savedController = try #require(subject.interfaceController)
        #expect(savedController === controller)
        let processor = try #require(subject.carPlayProcessor as? CarPlayProcessor)
        let presenter = try #require(subject.carPlayPresenter as? CarPlayPresenter)
        #expect(processor.presenter === presenter)
        #expect(presenter.processor === processor)
        #expect(processor.coordinator === subject)
        #expect(presenter.listTemplate != nil)
        #expect(subject.listTemplate === presenter.listTemplate)
        #expect(subject.listTemplate?.title == "Queue")
    }

    @Test("initializeInterface: initialized the interface")
    func initializeInterface() async throws {
        let controller = MockCarPlayInterfaceController()
        subject.interfaceController = controller
        let processor = MockProcessor<CarPlayAction, CarPlayState, Void>()
        subject.carPlayProcessor = processor
        let listTemplate = CPListTemplate(title: "Queue", sections: [CPListSection(items: [])])
        subject.listTemplate = listTemplate
        subject.initializeInterface()
        await #while(controller.methodsCalled.isEmpty)
        #expect(processor.thingsReceived == [.initial])
        #expect(controller.methodsCalled == ["setRootTemplate(_:animated:)"])
        #expect(controller.rootTemplate === listTemplate)
    }

    @Test("pushNowPlaying: pushes now playing")
    func pushNowPlaying() async throws {
        let controller = MockCarPlayInterfaceController()
        subject.interfaceController = controller
        subject.pushNowPlaying()
        await #while(controller.methodsCalled.isEmpty)
        #expect(controller.methodsCalled == ["pushTemplate(_:animated:)"])
        #expect(controller.pushedTemplate is CPNowPlayingTemplate)
    }

    @Test("disconnect: nilifies everything")
    func disconnect() {
        subject.interfaceController = MockCarPlayInterfaceController()
        subject.carPlayPresenter = MockReceiverPresenter<Void, CarPlayState>()
        subject.carPlayProcessor = MockProcessor<CarPlayAction, CarPlayState, Void>()
        subject.listTemplate = CPListTemplate(title: "yoho", sections: [])
        subject.disconnect()
        #expect(subject.interfaceController == nil)
        #expect(subject.carPlayPresenter == nil)
        #expect(subject.carPlayProcessor == nil)
        #expect(subject.listTemplate == nil)
    }
}
