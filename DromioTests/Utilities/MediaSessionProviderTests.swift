@testable import Dromio
import Testing
import NowPlaying
import Foundation

struct MediaSessionProviderTests {
    @Test("Provider provides a real media session")
    func provide() {
        let subject = MediaSessionProvider()
        let result = subject.provide(representable: MediaSessionManager())
        #expect(type(of: result) == MediaSession<MediaSessionManager>.self)
    }
}
