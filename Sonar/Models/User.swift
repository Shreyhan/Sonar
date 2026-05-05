import Foundation

// the only nullable item in user is image height/width, so i removed the unnecessary optionals.
// https://developer.spotify.com/documentation/web-api/reference/get-current-users-profile
struct User: Codable, Equatable {
    // display name can be "null" which is still a string.
    let displayName: String
    let externalUrls: ExternalUrls
    let href: String
    let id: String
    let images: [SpotifyImage]
    let type: String
    let uri: String
}

struct ExternalUrls: Codable, Equatable {
    let spotify: String
}

struct SpotifyImage: Codable, Equatable {
    let url: String
    let height: Int?
    let width: Int?
}

func getUser() async -> User? {
    guard let token = SpotifyAuthManager.shared.getAccessToken() else {
        print("Error fetching user: access token does not exist")
        return nil
    }
    do {
        return try await Networking.fetchAuthenticated(
            URL(string: "https://api.spotify.com/v1/me")!,
            token: token
        ) as User?
    } catch {
        print("Error fetching user: \(error)")
        return nil
    }
}
