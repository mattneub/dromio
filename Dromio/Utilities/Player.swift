import UIKit
import AVFoundation
import MediaPlayer
import os.log
import NowPlaying

/// Protocol expressing the public face of our Player class.
protocol PlayerType: Observable, Sendable {
    var currentSongIdPublisher: String? { get }
    var playerStatePublisher: Player.PlayerState { get }
    func play(url: URL, song: SubsonicSong)
    func play(url: URL, song: SubsonicSong, seconds: Double?)
    func playNext(url: URL, song: SubsonicSong)
    func playPause() async
    func clear() async
    func backgrounding() async
    func foregrounding() async
}

/// Extension that allows the caller to drop the `seconds` parameter from the `play` method.
extension PlayerType {
    func play(url: URL, song: SubsonicSong) {
        play(url: url, song: song, seconds: nil)
    }
}

/// Class that handles playing songs. This is far and away the most complex single type
/// in the app; it has many kinds of work to do, because it must respond to the user
/// asking to play a sequence, asking to play / pause in the app, and asking to play / pause
/// in the remove command center, and it must update the now playing info center and manage
/// the audio session. In addition, it publishes updates on what the player is doing, so that
/// other parts of the app can subscribe and stay apprised of what is happening.
@Observable
final class Player: NSObject, PlayerType, PlayerTrampolineTargetType, @MainActor MediaSessionRepresentable {

    let id: String

    var content: any MediaContentRepresentable? // MusicContent

    var playbackSnapshot: MediaPlaybackSnapshot? // playing state should include rate!

    var commands: [MediaCommand]

    /// The _real_ player. Set in the initializer.
    let player: any QueuePlayerType

    /// Function that obtains a reference to the remote command center. In this way we can be
    /// handed this function on initialization by the app or (with a mock) by the tests,
    /// without keeping a reference to the command center itself.
    let commandCenterProvider: (@Sendable () -> any RemoteCommandCenterType)

    /// Trampoline object that acts as the target of all MPRemoteCommandEvent actions.
    /// Set in the initializer.
    let trampoline: any PlayerTrampolineType

    /// Actor who talks to the audio session for us. Set in the initializer.
    let audioSessionActor: any AudioSessionActorType

    /// Task that loops forever, observing the player's current item.
    private var currentItemObservationTask: Task<Void, Never>?

    /// Task that loops forever, observing the player's rate.
    private var rateObservationTask: Task<Void, Never>?

    /// Task that loops forever, observing resumption notifications.
    private var resumptionObservationTask: Task<Void, Never>?

    /// Observation of the player periodically while it has items. We are currently not using this,
    /// and with luck we will not have to use it.
    // private var periodicObservation: Any?

    /// Public publisher of the current item. Who has ears to hear, let him hear.
    var currentSongIdPublisher: String?

    /// Public publisher of the current player state. Who has ears to hear, let him hear.
    var playerStatePublisher: PlayerState = .empty

    /// List of all songs we've ever been handed, accessed by song id. Thus, if we know the id
    /// of a song, we know its title and artist. Well, if a song is in the queue, we have its URL —
    /// and its URL, stripped of its extension, is its id. See `currentSongId`, below.
    var knownSongs = [String: SubsonicSong]()

    /// Initializer.
    /// - Parameters:
    ///   - player: A queue player, wrapped in a protocol for testing. By default, this will be
    ///     an AVQueuePlayer, and the app should not override this; only a test should use this parameter.
    ///   - commandCenterProvider: A function that provides a reference to the command center, wrapped in a
    ///     protocol for testing. By default, this function return the shared remote command center, and
    ///     the app should not override this; only a test should use this parameter.
    init(
        player: any QueuePlayerType = AVQueuePlayer(),
        commandCenterProvider: @Sendable @escaping () -> any RemoteCommandCenterType = { MPRemoteCommandCenter.shared() },
        trampoline: any PlayerTrampolineType = PlayerTrampoline(),
        audioSessionActor: any AudioSessionActorType = AudioSessionActor()
    ) {
        self.player = player
        self.commandCenterProvider = commandCenterProvider
        self.trampoline = trampoline
        self.audioSessionActor = audioSessionActor
        self.id = "DromioPlayer"
        self.commands = [
            .play {},
            .pause {},
            .skipForward(preferredIntervals: [30]) { interval in },
            .skipBackward(preferredIntervals: [30]) { interval in },
        ]
        super.init()
        // finishing configuring the trampoline
        trampoline.player = self
        // configure the command center
        let commandCenter = self.commandCenterProvider()
        commandCenter.play.addTarget(trampoline, action: #selector(PlayerTrampoline.doPlay(_:)))
        commandCenter.pause.addTarget(trampoline, action: #selector(PlayerTrampoline.doPause(_:)))
        commandCenter.skipBack.addTarget(trampoline, action: #selector(PlayerTrampoline.doSkipBack(_:)))
        commandCenter.skipBack.setInterval(30)
        commandCenter.skipForward.addTarget(trampoline, action: #selector(PlayerTrampoline.doSkipForward(_:)))
        commandCenter.skipForward.setInterval(30)
        commandCenter.changePlaybackPosition.isEnabled = false
        // prepare our various observations
        createObservations()
    }

    @MainActor
    deinit {
        currentItemObservationTask?.cancel()
        rateObservationTask?.cancel()
        resumptionObservationTask?.cancel()
        let commandCenter = commandCenterProvider()
        commandCenter.play.removeTarget(nil) // remove all
        commandCenter.pause.removeTarget(nil) // remove all
        commandCenter.skipForward.removeTarget(nil) // remove all
        commandCenter.skipBack.removeTarget(nil) // remove all
    }

    /// Called during initialization, to configure our player observations.
    private func createObservations() {
        let currentItemObservation = Observations { [weak self] in
            (self?.player as? AVPlayer)?.currentItem
        }
        currentItemObservationTask = Task.immediate { [weak self] in
            for await item in currentItemObservation {
                guard let self else { break }
                unlessTesting {
                    logger.info("current item change: \(String(describing: item), privacy: .public)")
                }
                await adjustNowPlayingItemToCurrentItem()
            }
        }
        let rateObservation = Observations { [weak self] in
            (self?.player as? AVPlayer)?.rate
        }
        rateObservationTask = Task.immediate { [weak self] in
            for await rate in rateObservation {
                guard let self else { break }
                unlessTesting {
                    logger.info("rate change: \(String(describing: rate), privacy: .public)")
                }
                await adjustNowPlayingItemToCurrentItem()
            }
        }
        // I would have preferred to use the MainActorMessage, but discovered I couldn't make one
        // to post it in the test (and it doesn't auto-convert)
        resumptionObservationTask = Task.immediate { [weak self] in
            let name = AVAudioSession.resumptionRecommendationNotification
            for await _ in NotificationCenter.default.notifications(named: name) {
                unlessTesting {
                    logger.info("interruption ended")
                }
                if self?.player.rate == 0 {
                    // "prime the pump" by activating session, signalling info center
                    unlessTesting {
                        logger.info("priming the pump")
                    }
                    await self?.doPlay(updateOnly: false)
                    await self?.doPause()
                }
            }
        }

    }

    /// Called by observations, when the player's current item or rate changes.
    private func adjustNowPlayingItemToCurrentItem() async {
        if currentSong != nil {
            await doPlay(updateOnly: true)
        } else if player.currentItem == nil && player.rate == 1 { // reached end of queue
            await clear()
        }
        currentSongIdPublisher = currentSongId
    }

    /// Utility to obtain the song id of player's current item, based on its URL.
    var currentSongId: String? {
        if let currentItem = player.currentItem, let url = (currentItem.asset as? AVURLAsset)?.url {
            // well, it depends if we're playing by streaming or from a download, doesn't it?
            if url.scheme == "file" {
                return url.deletingPathExtension().lastPathComponent
            } else if url.scheme == "http" || url.scheme == "https" {
                if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                    if let queries = components.queryItems {
                        if let idItem = queries.first(where: { $0.name == "id" }) {
                            return idItem.value
                        }
                    }
                }
            }
        }
        return nil
    }

    /// Utility to obtain the current song, based on the current song id and the known songs.
    var currentSong: SubsonicSong? {
        if let id = currentSongId, let song = knownSongs[id] {
            return song
        }
        return nil
    }

    /// Stop playing, remove the existing queue, and create a new queue starting with the resource
    /// at the given URL, and start playing. If the `seconds` parameter is not nil, we are resuming.
    /// - Parameters:
    ///   - url: URL of the resource. May be local (file) or remote (http(s)). But if the `seconds`
    ///   parameter is not nil, expected to be local (file); we cannot resume a song that
    ///   has not been downloaded beforehand.
    ///   - song: SubsonicSong info associated with this URL.
    ///   - seconds: The position, in seconds, at which to begin playing. If nil, we
    ///   simply start playing.
    func play(url: URL, song: SubsonicSong, seconds: Double?) {
        // removePeriodicObservation()
        player.pause()
        services.nowPlayingInfo.clear()
        player.removeAllItems()
        player.insert(AVPlayerItem(url: url), after: nil)
        player.actionAtItemEnd = .advance
        unlessTesting {
            logger.info("playing! \(url, privacy: .public)")
        }
        knownSongs[song.id] = song // order matters
        Task.immediate { @MainActor in
            if let seconds {
                // This is the only point at which the `seconds` parameter matters. If zero, we
                // skip this step; we just start playing. But if not zero, do mild seek-then-play dance.
                let targetTime = CMTime(seconds: seconds, preferredTimescale: 1)
                _ = await player.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero)
                try? await unlessTesting {
                    try? await Task.sleep(for: .seconds(0.1))
                }
            }
            await doPlay(updateOnly: false)
        }
    }

    /// Without pausing (or playing), queue the resource at the given URL at the end of the
    /// current queue.
    /// - Parameters:
    ///   - url: URL of the resource. May be local (file) or remote (http(s)).
    ///   - song: SubsonicSong info associated with this URL.
    func playNext(url: URL, song: SubsonicSong) {
        player.insert(AVPlayerItem(url: url), after: nil) // "nil" means "at the end" (oddly enough)
        knownSongs[song.id] = song
    }

    /// Major workhorse. Assert our session; if we are not actually playing, play; update now
    /// playing info; and update our current song publisher.
    /// - Parameter updateOnly: Flag. If true, do all the updating, but don't actually play.
    ///   If false, the caller means _really_ play.
    func doPlay(updateOnly: Bool) async {
        unlessTesting {
            logger.info("activating session")
        }
        _ = try? await audioSessionActor.activate(options: [])
        if player.rate == 0 && !updateOnly {
            unlessTesting {
                logger.info("telling player to play")
            }
            player.play()
            // configurePeriodicObservation()
        }
        if let song = currentSong {
            if player.rate == 0 {
                services.nowPlayingInfo.paused(song: song, at: player.currentTime().seconds)
                playerStatePublisher = .paused(at: player.currentTime().seconds)
            } else {
                services.nowPlayingInfo.playing(song: song, at: player.currentTime().seconds)
                playerStatePublisher = .playing
            }
        }
        currentSongIdPublisher = currentSongId
    }

    /// Implementation of both `doSkipBack` and `doSkipForward`, i.e. combined response
    /// to remote command center saying `skipBack` or `skipForward`.
    func skip(interval: TimeInterval) async {
        let targetTime = player.currentTime() + CMTime(seconds: interval, preferredTimescale: 1)
        if await player.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero) {
            await self.doPlay(updateOnly: true)
        }
    }

    /// Pause the queue player. If playing, this will trigger a rate change which will call `doPlay` to update everything.
    func doPause() async {
        player.pause()
    }

    /// Public toggle, used by the playpause button in the playlist interface.
    func playPause() async {
        if player.rate > 0 {
            await doPause()
        } else {
            await doPlay(updateOnly: false)
        }
    }

    /// Tear down everything: stop playing and empty the queue, throw away the known songs,
    /// remove our info from the now playing info center, deactivate the session, notify that
    /// there is now no current song.
    func clear() async {
        // removePeriodicObservation()
        player.pause()
        player.removeAllItems()
        knownSongs.removeAll()
        services.nowPlayingInfo.clear()
        currentSongIdPublisher = nil
        playerStatePublisher = .empty
        unlessTesting {
            logger.info("deactivating session")
        }
        _ = try? await audioSessionActor.deactivate(options: [])
    }

    /// We are advised to deactivate on backgrounding if not actively playing, to avoid
    /// a confusing extra "interruption" notification later. So this method is called from
    /// the scene delegate, and we do exactly that.
    func backgrounding() async {
        if player.rate == 0 {
            unlessTesting {
                logger.info("deactivating session")
            }
            _ = try? await audioSessionActor.deactivate(options: [])
        }
    }

    /// Called by the scene delegate. Just to be on the safe side, update all our info when we
    /// return from the background, _if we are already playing._ If we are not already playing,
    /// do nothing, because we don't want to grab the now playing info center and audio session
    /// away from someone else who may have it. If the user wants to resume playing, that's what
    /// the playpause button is for.
    func foregrounding() async {
        try? await audioSessionActor.setCategory(.playback)
        if player.rate > 0 {
            await doPlay(updateOnly: true)
        }
    }

    /// Enum describing the state of the player.
    enum PlayerState: Equatable {
        case empty
        case playing
        case paused(at: Double)
    }
}

/*
 I would really rather not have to do frequent periodic checking and updating, but occasionally
 the now playing info just goes bonkers, so it seems like it might be necessary. Just in case,
 I am sequestering them in this extension and putting them behind a sort of feature flag.
 */
/*
extension Player {
    static var usePeriodicObservation = false

    func configurePeriodicObservation() {
        guard Self.usePeriodicObservation else {
            return
        }
        guard periodicObservation == nil else {
            return
        }
        periodicObservation = player.addPeriodicTimeObserver(
            forInterval: CMTime(value: 1, timescale: 2),
            queue: .main
        ) { [weak self] time in
            Task.immediate {
                await self?.doPlay(updateOnly: true)
            }
        }
    }

    func removePeriodicObservation() {
        guard Self.usePeriodicObservation else {
            return
        }
        guard let periodicObservation else {
            return
        }
        player.removeTimeObserver(periodicObservation)
        self.periodicObservation = nil
    }
}
 */
