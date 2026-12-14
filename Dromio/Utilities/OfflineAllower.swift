import Foundation

/// Public face of our offline allower.
protocol OfflineAllowerType {
    func offlineSongs() async -> [(URL, SubsonicSong)]
}

/// Small object embodying the logic of whether the user can enter offline mode and,
/// if so, what songs can appear there.
struct OfflineAllower: OfflineAllowerType {
    func offlineSongs() async -> [(URL, SubsonicSong)] {
        var songs = [(URL, SubsonicSong)]()
        // intersect the current playlist with downloads
        for song in services.currentPlaylist.list {
            if let url = try? await services.download.downloadedURL(for: song) {
                songs.append((url, song))
            }
        }
        return songs
    }
}
