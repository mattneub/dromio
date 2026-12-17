import CarPlay

/// Class that stands in as the presenter for the module. We are not allowed to subclass
/// CPListTemplate; well, we can subclass it, but if we push the subclass instance onto the
/// interface, we crash. Therefore, instead of _being_ the CPListTemplate, we _have_ the
/// CPListTemplate as a property. But we are still responsible for communicating interface
/// changes to it, and for relaying user actions from it.
final class CarPlayPresenter: ReceiverPresenter {
    /// Reference to the module processor. Set by the coordinator when the module is created.
    weak var processor: any Receiver<CarPlayAction>?

    /// Reference to the list template. Set by the coordinator when the module is created.
    /// Retained by the coordinator, but this is our interface so we need this reference, as we
    /// are responsible for configuring what it displays. It is typed as a protocol so we can
    /// mock it for testing.
    weak var listTemplate: any ListTemplateType?

    func present(_  state: CarPlayState) async {
        let items = state.pairs.enumerated().map { index, pair in
            let song = pair.1
            let detail: [String] = [song.album, song.artist].compactMap { $0 }
            let item = CPListItem(text: song.title, detailText: detail.joined(separator: " — "))
            item.handler = { [weak self] _, completion in
                self?.tapped(index)
                completion()
            }
            return item
        }
        let section = CPListSection(items: items)
        listTemplate?.updateSections([section])
    }

    func tapped(_ index: Int) {
        Task.immediate {
            await processor?.receive(.tap(index))
        }
    }
}
