@testable import Dromio
import Testing
import Foundation
import CarPlay

struct SceneDelegateCarPlayTests {
    @Test("bootstrap: calls coordinator as expected")
    func bootstrap() {
        let subject = SceneDelegateCarPlay()
        let coordinator = MockCarPlayCoordinator()
        subject.coordinator = coordinator
        let controller = MockCarPlayInterfaceController()
        subject.bootstrap(controller)
        #expect(coordinator.methodsCalled == ["buildModule(_:)", "initializeInterface()"])
        #expect(coordinator.interfaceController === controller)
    }

    @Test("teardown: calls coordinator as expected")
    func teardown() {
        let subject = SceneDelegateCarPlay()
        let coordinator = MockCarPlayCoordinator()
        subject.coordinator = coordinator
        subject.tearDown()
        #expect(coordinator.methodsCalled == ["disconnect()"])
    }
}
