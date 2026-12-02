@testable import Dromio
import Foundation

final class MockPingPickDeleteServerEnabler: PingPickDeleteServerEnablerType {
    var methodsCalled: [String] = []
    var boolToReturn = false

    func enablePickDeleteServer() -> Bool {
        methodsCalled.append(#function)
        return boolToReturn
    }
}
