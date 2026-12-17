@testable import Dromio
import Foundation
import CarPlay

final class MockCarPlayInterfaceController: CarPlayInterfaceControllerType {
    var methodsCalled = [String]()
    var rootTemplate: CPTemplate?
    var pushedTemplate: CPTemplate?

    func setRootTemplate(
        _ rootTemplate: CPTemplate,
        animated: Bool
    ) async throws -> Bool {
        methodsCalled.append(#function)
        self.rootTemplate = rootTemplate
        return true
    }

    func pushTemplate(
    _ templateToPush: CPTemplate,
    animated: Bool
    ) async throws -> Bool {
        methodsCalled.append(#function)
        self.pushedTemplate = templateToPush
        return true
    }

}
