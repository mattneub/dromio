@testable import Dromio
import Testing
import Foundation

struct PingPickDeleteServerEnablerTests {
    let subject = PingPickDeleteServerEnabler()
    let persistence = MockPersistence()

    init() {
        services.persistence = persistence
    }

    @Test("enabler returns true/false depending whether there are servers")
    func servers() {
        do {
            persistence.servers = nil
            let result = subject.enablePickDeleteServer()
            #expect(result == false)
        }
        do {
            persistence.servers = []
            let result = subject.enablePickDeleteServer()
            #expect(result == false)
        }
        do {
            persistence.servers = [try! .init(scheme: "https", host: "h", port: "1", username: "u", password: "p")]
            let result = subject.enablePickDeleteServer()
            #expect(result == true)
        }
    }
}
