import NowPlaying
import Foundation

/// Extension that injects trampoline commands into MediaCommand, so we can test.
extension MediaCommand {
    static var playAction: (() async throws -> Void)?
    static var pauseAction: (() async throws -> Void)?
    static var skipForwardAction: ((TimeInterval) async throws -> Void)?
    static var forwardInterval: TimeInterval?
    static var skipBackwardAction: ((TimeInterval) async throws -> Void)?
    static var backwardInterval: TimeInterval?

    static func doPlay(_ action: @escaping () async throws -> Void) -> MediaCommand {
        playAction = action
        return .play(action)
    }

    static func doPause(_ action: @escaping () async throws -> Void) -> MediaCommand {
        pauseAction = action
        return .pause(action)
    }

    static func doSkipForward(forwardInterval: TimeInterval, _ action: @escaping (TimeInterval) async throws -> Void) -> MediaCommand {
        self.forwardInterval = forwardInterval
        skipForwardAction = action
        return .skipForward(preferredIntervals: [forwardInterval], action)
    }

    static func doSkipBackward(backwardInterval: TimeInterval, _ action: @escaping (TimeInterval) async throws -> Void) -> MediaCommand {
        self.backwardInterval = backwardInterval
        skipBackwardAction = action
        return .skipBackward(preferredIntervals: [backwardInterval], action)
    }
}

