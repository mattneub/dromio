@testable import Dromio
import Foundation

final class MockOfflineAllower: OfflineAllowerType {
    var listToReturn = [(URL, SubsonicSong)]()
    var methodsCalled = [String]()

    func offlineSongs() async -> [(URL, SubsonicSong)] {
        methodsCalled.append(#function)
        return listToReturn
    }
}
