@testable import Dromio
import Foundation
import CarPlay

final class MockCarPlayCoordinator: CarPlayCoordinatorType {
    var interfaceController: any CarPlayInterfaceControllerType?
    var methodsCalled = [String]()

    func buildModule(_ interfaceController: any CarPlayInterfaceControllerType) {
        self.interfaceController = interfaceController
        methodsCalled.append(#function)
    }

    func initializeInterface() {
        methodsCalled.append(#function)
    }

    func pushNowPlaying() {
        methodsCalled.append(#function)
    }

    func disconnect() {
        methodsCalled.append(#function)
    }

}
