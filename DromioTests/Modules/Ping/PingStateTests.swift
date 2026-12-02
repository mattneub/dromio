@testable import Dromio
import Testing

struct PingStateTests {
    @Test("choose folder enablement depends on folder count")
    func chooseFolder() {
        var state = PingState()
        state.folders = []
        #expect(state.enablePickFolderButton == false)
        state.folders = [.init(id: 1, name: "ho")]
        #expect(state.enablePickFolderButton == false)
        state.folders = [.init(id: 1, name: "ho"), .init(id: 2, name: "ha")]
        #expect(state.enablePickFolderButton == true)
    }
}
