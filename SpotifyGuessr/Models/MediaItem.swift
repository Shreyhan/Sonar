protocol MediaItem: Identifiable {
    var id: String { get }
    var name: String { get }
    var mediaImages: [SpotifyImage] { get }
    var totalTracks: Int { get }
    var owners: String { get }
    var placeholderIcon: String { get }
    var isPlaylist: Bool { get }
}
