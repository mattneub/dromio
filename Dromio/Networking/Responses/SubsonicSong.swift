import Foundation
import NowPlaying

/// Type of the array element of the `song` property of the SubsonicAlbum.
/// Serves as data for the actual app.
struct SubsonicSong: Codable, Equatable {
    let id: String
    let title: String
    let album: String?
    let artist: String?
    let displayComposer: String?
    let track: Int?
    let year: Int?
    let albumId: String?
    let suffix: String?
    let duration: Double?
    let contributors: [Contributor]?
    // Lots of other stuff I'm ignoring...
    // This, however, is internal to the app:
    var downloaded: Bool = false
    // Because of that one internal property, I am forced to add a CodingKeys enum! Sheesh.
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case album
        case artist
        case displayComposer
        case track
        case year
        case albumId
        case suffix
        case duration
        case contributors
    }

    /// Purely so test actor can get at this property.
    nonisolated
    var myId: String { self.id }
}

/// Derive a MusicContent struct from a song. This is a tremendous convenience for the Player.
extension SubsonicSong {
    var content: MusicContent {
        .init(
            id: id,
            songTitle: title,
            artistName: artist ?? "",
            albumName: album ?? "",
            type: .audio,
            duration: .finite(duration ?? 0),
            artwork: nil
        )
    }
}

/// Type of the SubsonicSong `contributors` array element.
struct Contributor: Codable, Equatable {
    let role: String
    let artist: SubsonicArtist // just name and id
}
