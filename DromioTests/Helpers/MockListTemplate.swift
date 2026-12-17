@testable import Dromio
import Foundation
import CarPlay

final class MockListTemplate: ListTemplateType {
    var methodsCalled = [String]()
    var sections = [CPListSection]()

    func updateSections(_ sections: [CPListSection]) {
        methodsCalled.append(#function)
        self.sections = sections
    }

}
