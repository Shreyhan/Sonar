import Foundation
import GameplayKit

struct Track: Identifiable, Codable{
    let album: Album? //href has full info about album
    let artists: [Artist]?
    let discNumber: Int? //usually 1, unless album has more than 1...obviously
    let durationMs: Int? //length in ms
    let explicit: Bool? //true - is explicit, false - isn't or unknown
    let externalIds: ExternalIds?
    let externalUrls: ExternalUrls?
    let href: String?
    let id: String?
    let isPlayable: Bool? //true - track is playable in given market, false - is not
    let restrictions: Reason?
    let name: String?
    let trackNumber: Int? //if also has more than 1 disc then its num on that disc
    let type: String? //should be "track" for tracks
    let uri: String?
    let isLocal: Bool?
}

struct Reason: Codable {
    let reason: String?
}

struct Artist: Codable {
    let externalUrls: ExternalUrls?
    let href: String? //link to webAPi endpoint giving full details of artist
    let id: String?
    let name: String?
    let type: String?
    let uri: String?
}

func getTracks(_ source: any MediaItem) async -> [Track] {
    var tracks: [Track] = []
    
    if source.isPlaylist {
        var nextURL: URL? = URL(string: "https://api.spotify.com/v1/playlists/\(source.id)/tracks?limit=100")
        while let url = nextURL {
            do {
                let response: PlaylistTracksResponse = try await SpotifyAuthManager.shared.fetch(url)
                tracks.append(contentsOf: response.items.compactMap { $0.track })
                nextURL = response.next.flatMap { URL(string: $0) }
            } catch {
                print("Failed to load playlist tracks page: \(error)")
                break
            }
        }
    } else {
        do {
            let url = URL(string: "https://api.spotify.com/v1/albums/\(source.id)/tracks")!
            let albumTracks: AlbumTracks = try await SpotifyAuthManager.shared.fetch(url)
            tracks = albumTracks.items
        } catch {
            print("Failed to load tracks: \(error.localizedDescription)")
        }
    }
    
    return tracks
}

// Convenience for formatting an array of artists into a single comma-separated string
// map iterates each Artist, `$0` refers to the current Artist element
// and extracts its name (or "Unknown" if nil), then joins them with ", "
extension Array where Element == Artist {
    var displayNames: String {
        map { $0.name ?? "Unknown" }.joined(separator: ", ")
    }
}

// gamekit needed to shuffle using a seed, need this so we can have the same tracks + order in multiplayer
func shuffleTracks(_ tracks: [Track], seed: UInt64? = nil) -> [Track] {
    let source = GKMersenneTwisterRandomSource(seed: seed ?? UInt64.random(in: 0...UInt64.max))
    return source.arrayByShufflingObjects(in: tracks) as! [Track]
}

struct ExternalIds: Codable {
    let isrc: String? // international standard recording code
    let ean: String? // international artical number
    let upc: String? // universal product code
}

let testTracks = [
    Track(album: nil, artists: [Artist(externalUrls: nil, href: nil, id: "a1", name: "Artist One", type: "artist", uri: nil)], discNumber: 1, durationMs: 210000, explicit: false, externalIds: nil, externalUrls: nil, href: nil, id: "t1", isPlayable: true, restrictions: nil, name: "Track One", trackNumber: 1, type: "track", uri: nil, isLocal: false),
    Track(album: nil, artists: [Artist(externalUrls: nil, href: nil, id: "a2", name: "Artist Two", type: "artist", uri: nil)], discNumber: 1, durationMs: 185000, explicit: true, externalIds: nil, externalUrls: nil, href: nil, id: "t2", isPlayable: true, restrictions: nil, name: "Track Two", trackNumber: 2, type: "track", uri: nil, isLocal: false),
    Track(album: nil, artists: [Artist(externalUrls: nil, href: nil, id: "a3", name: "Artist Three", type: "artist", uri: nil)], discNumber: 1, durationMs: 243000, explicit: false, externalIds: nil, externalUrls: nil, href: nil, id: "t3", isPlayable: true, restrictions: nil, name: "Track Three", trackNumber: 3, type: "track", uri: nil, isLocal: false),
]

