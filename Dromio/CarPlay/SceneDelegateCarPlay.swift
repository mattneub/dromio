import CarPlay

/// Warning: no tests on this class!

final class SceneDelegateCarPlay: UIResponder, CPTemplateApplicationSceneDelegate {
    var interfaceController: CPInterfaceController?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        Task.immediate {
            self.interfaceController = interfaceController
            let nowPlaying = CPNowPlayingTemplate.shared
            let songs = await services.offlineAllower.offlineSongs()
            let items = songs.map { url, song in
                let detail: [String] = [song.album, song.artist].compactMap { $0 }
                let item = CPListItem(text: song.title, detailText: detail.joined(separator: " — "))
                item.handler = { item, completion in
                    Task.immediate {
                        services.player.play(url: url, song: song)
                        completion()
                        _ = try? await interfaceController.pushTemplate(nowPlaying, animated: unlessTesting(true))
                    }
                }
                return item
            }
            let section = CPListSection(items: items)
            let list = CPListTemplate(title: "Queue", sections: [section])
            _ = try? await interfaceController.setRootTemplate(list, animated: unlessTesting(true))
            if services.player.playerStatePublisher == .playing {
                _ = try? await interfaceController.pushTemplate(nowPlaying, animated: unlessTesting(true))
            }
        }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
    }
}
