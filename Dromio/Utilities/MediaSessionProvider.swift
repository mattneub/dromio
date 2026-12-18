import NowPlaying

/// Protocol that describes MediaSession, so we can mock it.
protocol MediaSessionType: AnyObject {
    associatedtype Representable where Representable: MediaSessionRepresentable
    func requestToBecomeApplicationPrimary() async throws
}

/// Extension where MediaSession adopts our protocol.
extension MediaSession: MediaSessionType {}

/// Service class that generates a MediaSession. It is nonfinal so we can subclass it
/// with a mock for testing.
class MediaSessionProvider {
    @MainActor init() {}
    func provide<T: MediaSessionRepresentable>(representable: T) -> any MediaSessionType {
        return MediaSession(representable)
    }
}
