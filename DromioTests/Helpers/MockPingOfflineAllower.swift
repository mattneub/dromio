@testable import Dromio
import Foundation

final class MockPingOfflineAllower: PingOfflineAllowerType {
    var boolToReturn = false
    var methodsCalled = [String]()

    func canShowOfflineModeButton() async -> Bool {
        methodsCalled.append(#function)
        return boolToReturn
    }
}
