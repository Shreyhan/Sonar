import Foundation
import SwiftData

struct Album: Identifiable, Codable, MediaItem {
    let albumType: String
    let totalTracks: Int
    let externalUrls: ExternalUrls
    let href: String
    let id: String //Spotify ID for Album
    let images: [SpotifyImage] //Cover art for album in various sizes
    let name: String
    let releaseDate: String
    let releaseDatePrecision: String //possible vals: "year", "month", "day"
    let restrictions: Reason?
    let type: String //allowed vals: "album"
    let uri: String //spotify URI for the album
    let artists: [Artist] //artists on an album, each artist has a link in href for more detailed info
//    
    // conforming to mediaitem
    var mediaImages: [SpotifyImage] { images }
    var owners: String {
        artists.displayNames
    }
    var placeholderIcon: String { "music.note" }
    var isPlaylist: Bool { false }
}

struct AlbumTracks: Codable {
    let limit: Int
    let next: String?
    let total: Int
    let items: [Track]
}

struct AlbumItem: Identifiable, Codable {
    let addedAt: String
    let album: Album
    var id: String { album.id }
}

struct UserAlbumsResponse: Codable {
    let items: [AlbumItem]
    let total: Int
    let limit: Int
    let next: String?
}

struct SearchAlbumsResponse: Codable {
    let albums: AlbumSearchItem
}

struct AlbumSearchItem: Codable {
    let items: [Album]
}

func getAlbumById(_ id: String) async -> Album? {
    do {
        if let url = URL(string: "https://api.spotify.com/v1/albums/\(id)") {
            let response: Album = try await SpotifyAuthManager.shared.fetch(url)
            return response
        }
    } catch {
        print("Failed to load albums: \(error.localizedDescription)")
    }
    return nil
}

@Model
class FavoriteAlbum {
    var id: String
    
    init(id: String) {
        self.id = id
    }
}


let testAlbum = Album(
    albumType: "album",
    totalTracks: 12,
    externalUrls: ExternalUrls(spotify: "https://open.spotify.com/album/0l8zYqoUeBYg47Gmevq9HZ"),
    href: "https://api.spotify.com/v1/albums/0l8zYqoUeBYg47Gmevq9HZ?locale=en-US%2Cen%3Bq%3D0.9",
    id: "0l8zYqoUeBYg47Gmevq9HZ",
    images: [
        SpotifyImage(url: "https://i.scdn.co/image/ab67616d0000b2739a336bfb6d40bbd90a507417", height: 640, width: 640),
        SpotifyImage(url: "https://i.scdn.co/image/ab67616d00001e029a336bfb6d40bbd90a507417", height: 300, width: 300),
        SpotifyImage(url: "https://i.scdn.co/image/ab67616d000048519a336bfb6d40bbd90a507417", height: 64, width: 64)
    ],
    name: "The Art of Loving",
    releaseDate: "2025-09-26",
    releaseDatePrecision: "day",
    restrictions: nil,
    type: "album",
    uri: "spotify:album:0l8zYqoUeBYg47Gmevq9HZ",
    artists: [
        Artist(
            externalUrls: ExternalUrls(spotify: "https://open.spotify.com/artist/00x1fYSGhdqScXBRpSj3DW"),
            href: "https://api.spotify.com/v1/artists/00x1fYSGhdqScXBRpSj3DW",
            id: "00x1fYSGhdqScXBRpSj3DW",
            name: "Olivia Dean",
            type: "artist",
            uri: "spotify:artist:00x1fYSGhdqScXBRpSj3DW"
        )
    ]
)

let testAlbum2 = Album(
    albumType: "album",
    totalTracks: 17,
    externalUrls: ExternalUrls(spotify: "https://open.spotify.com/album/1ZSBGvgxsWbX1i5gdz4gUM"),
    href: "https://api.spotify.com/v1/albums/1ZSBGvgxsWbX1i5gdz4gUM",
    id: "1ZSBGvgxsWbX1i5gdz4gUM",
    images: [
        SpotifyImage(url: "https://i.scdn.co/image/ab67616d0000b2733947563ab72783a0eca88fab", height: 640, width: 640),
        SpotifyImage(url: "https://i.scdn.co/image/ab67616d00001e023947563ab72783a0eca88fab", height: 300, width: 300),
        SpotifyImage(url: "https://i.scdn.co/image/ab67616d000048513947563ab72783a0eca88fab", height: 64, width: 64)
    ],
    name: "The Last Goodbye (Deluxe Edition)",
    releaseDate: "2023-04-26",
    releaseDatePrecision: "day",
    restrictions: nil,
    type: "album",
    uri: "spotify:album:1ZSBGvgxsWbX1i5gdz4gUM",
    artists: [
        Artist(
            externalUrls: ExternalUrls(spotify: "https://open.spotify.com/artist/21mKp7DqtSNHhCAU2ugvUw"),
            href: "https://api.spotify.com/v1/artists/21mKp7DqtSNHhCAU2ugvUw",
            id: "21mKp7DqtSNHhCAU2ugvUw",
            name: "ODESZA",
            type: "artist",
            uri: "spotify:artist:21mKp7DqtSNHhCAU2ugvUw"
        )
    ]
)
