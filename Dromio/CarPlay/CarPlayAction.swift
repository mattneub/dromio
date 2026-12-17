import Foundation

/// Actions sent by CarPlayPresenter to CarPlayProcessor.
enum CarPlayAction: Equatable {
    case initial
    case tap(Int)
}
