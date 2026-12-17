import CarPlay

/// Protocol embodying the public interface for our CarPlay coordinator.
protocol CarPlayCoordinatorType: AnyObject {
    /// Construct the entire module.
    func buildModule(_ interfaceController: any CarPlayInterfaceControllerType)

    /// Initialize the interface. Must be called after `buildModule`.
    func initializeInterface()

    /// Push the Now Playing template onto the stack.
    func pushNowPlaying()

    /// Tear down the CarPlay interface and module.
    func disconnect()
}

/// CarPlay is a completely separate scene from the normal interface, and does not involve
/// view controllers or views. It is managed very differently from normal iOS interface.
/// Therefore it gets its own coordinator, which is rooted in the CarPlay scene delegate.
final class CarPlayCoordinator: CarPlayCoordinatorType {
    /// Retain the interface controller.
    var interfaceController: any CarPlayInterfaceControllerType?

    /// Retain the processor.
    var carPlayProcessor: any Processor<CarPlayAction, CarPlayState, Void>?

    /// Unusually, retain the presenter! This is because the presenter is not what gets
    /// pushed onto the interface, so we need another way of retaining it.
    var carPlayPresenter: any ReceiverPresenter<Void, CarPlayState>?

    /// Also unusually, retain the presenter's list template.
    var listTemplate: CPListTemplate?

    func buildModule(_ interfaceController: any CarPlayInterfaceControllerType) {
        self.interfaceController = interfaceController
        let processor = CarPlayProcessor()
        self.carPlayProcessor = processor
        let presenter = CarPlayPresenter()
        self.carPlayPresenter = presenter
        processor.presenter = presenter
        processor.coordinator = self
        presenter.processor = processor
        let listTemplate = CPListTemplate(title: "Queue", sections: [CPListSection(items: [])])
        presenter.listTemplate = listTemplate
        self.listTemplate = listTemplate
    }

    func initializeInterface() {
        Task.immediate {
            await self.carPlayProcessor?.receive(.initial)
            guard let listTemplate = self.listTemplate else { return }
            _ = try? await self.interfaceController?.setRootTemplate(listTemplate, animated: unlessTesting(true))
        }
    }

    func pushNowPlaying() {
        Task.immediate {
            try? await self.interfaceController?.pushTemplate(CPNowPlayingTemplate.shared, animated: unlessTesting(true))
        }
    }

    func disconnect() {
        interfaceController = nil
        carPlayPresenter = nil
        carPlayProcessor = nil
        listTemplate = nil
    }
}
