import CarPlay
import Foundation

/// Class embodying the logic and holding the data for the module.
final class CarPlayProcessor: Processor {
    /// Reference to the presenter of the state. Set by the coordinator at module creation.
    weak var presenter: any ReceiverPresenter<Void, CarPlayState>?

    /// Reference to the coordinator. Set by the coordinator at module creation.
    weak var coordinator: any CarPlayCoordinatorType?

    /// State object, to be presented by the presenter.
    var state = CarPlayState()

    /// Task that loops listening for notifications that the current playlist changed.
    var task: Task<Void, Never>?

    init() {
        /// Construct looping task that listens for notifications. What we do if we get one is
        /// just like what we do on `.initial`, basically: construct the state and present it.
        /// The idea here is that if the user (wrongly) plays with the phone while hooked to
        /// CarPlay and modifies the queue, we reflect the change in our interface.
        self.task = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .currentPlaylistChanged) {
                guard let self else { break }
                let pairs = await services.offlineAllower.offlineSongs()
                state.pairs = pairs
                await presenter?.present(state)
            }
        }
    }

    func receive(_ action: CarPlayAction) async {
        switch action {
        case .initial: // from the coordinator at module creation
            let pairs = await services.offlineAllower.offlineSongs()
            state.pairs = pairs
            await presenter?.present(state)
            if services.player.playerStatePublisher == .playing {
                coordinator?.pushNowPlaying()
            }
        case .tap(let index): // from the presenter when user picks a list item
            let pair = state.pairs[index]
            services.player.play(url: pair.url, song: pair.song)
            for pair in state.pairs[index...].dropFirst() {
                services.player.playNext(url: pair.url, song: pair.song)
            }
            coordinator?.pushNowPlaying()
        }
    }

    @MainActor deinit {
        task?.cancel()
    }
}
