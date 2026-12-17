import CarPlay

/// Protocol describing CPInterfaceController, so we can mock it for testing.
protocol CarPlayInterfaceControllerType: AnyObject {
    func setRootTemplate(
        _ rootTemplate: CPTemplate,
        animated: Bool
    ) async throws -> Bool

    func pushTemplate(
        _ templateToPush: CPTemplate,
        animated: Bool
    ) async throws -> Bool
}

extension CPInterfaceController: CarPlayInterfaceControllerType {}

protocol ListTemplateType: AnyObject {
    func updateSections(_ sections: [CPListSection])
}

extension CPListTemplate: ListTemplateType {}
