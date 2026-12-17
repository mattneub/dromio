import CarPlay

/// Delegate for the car play scene (declared in the Info.plist).
final class SceneDelegateCarPlay: UIResponder, CPTemplateApplicationSceneDelegate {
    /// The coordinator for the module is rooted here. This is a public var so we can mock it
    /// for testing.
    var coordinator: any CarPlayCoordinatorType? = CarPlayCoordinator()

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        unlessTesting {
            bootstrap(interfaceController)
        }
    }

    func bootstrap(_ interfaceController: any CarPlayInterfaceControllerType) {
        coordinator?.buildModule(interfaceController)
        coordinator?.initializeInterface()
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        unlessTesting {
            tearDown()
        }
    }

    func tearDown() {
        coordinator?.disconnect()
    }
}
