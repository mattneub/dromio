import Foundation

/// State object handed by the processor to the presenter.
struct CarPlayState {
    var pairs = [(url: URL, song: SubsonicSong)]()
}
