import Foundation
import SwiftData

struct Playlist: Identifiable, Codable, MediaItem {
    let collaborative: Bool?
    let description: String? //is Nullable
    let externalUrls: ExternalUrls? //double check if needs to be array for dis one
    let href: String?
    let id: String
    let images: [SpotifyImage]?
    let name: String
    let owner: Owner?
    let `public`: Bool?
    let snapshotId: String?
    let items: PlaylistTracksRef?
    let type: String?
    let uri: String?
    
    // conforming to mediaitem
    var mediaImages: [SpotifyImage] {
        images ?? []
    }
    var totalTracks: Int {
        items?.total ?? 0
    }
    var owners: String {
        owner?.displayName ?? "Unkown owner"
    }
    var placeholderIcon: String { "music.note.list" }
    var isPlaylist: Bool { true }
}

struct Owner: Codable {
    let externalUrls: ExternalUrls?
    let href: String?
    let id: String?
    let type: String?
    let uri: String?
    let displayName: String?
}

struct PlaylistTracksRef: Codable {
    let href: String?
    let total: Int
}

struct PlaylistTracksResponse: Codable {
    let items: [PlaylistTrackItem]
    let total: Int
    let limit: Int
    let next: String?
}

struct PlaylistTrackItem: Codable {
    let addedAt: String?
    let addedBy: Owner?
    let isLocal: Bool?
    let track: Track?
}

struct UserPlaylistsResponse: Codable {
    let items: [Playlist]
    let total: Int
    let limit: Int
    let next: String?
}

func getPlaylistById(_ id: String) async -> Playlist? {
    do {
        if let url = URL(string: "https://api.spotify.com/v1/playlists/\(id)") {
            let response: Playlist = try await SpotifyAuthManager.shared.fetch(url)
            return response
        }
    } catch {
        print("Failed to load playlists: \(error.localizedDescription)")
    }
    return nil
}

@Model
class FavoritePlaylist {
    var id: String
    
    init(id: String) {
        self.id = id
    }
}

let testPlaylist = Playlist(
    collaborative: false,
    description: "A test playlist",
    externalUrls: ExternalUrls(spotify: "https://open.spotify.com/playlist/test"),
    href: "https://api.spotify.com/v1/playlists/test",
    id: "test",
    images: [SpotifyImage(url: "https://i.scdn.co/image/ab67616d0000b2733947563ab72783a0eca88fab", height: 640, width: 640)],
    name: "My Playlist",
    owner: Owner(externalUrls: nil, href: nil, id: "user1", type: "user", uri: nil, displayName: "Test User"),
    public: true,
    snapshotId: "string",
    items: PlaylistTracksRef(href: nil, total: 25),
    type: "playlist",
    uri: "spotify:playlist:test"
)
