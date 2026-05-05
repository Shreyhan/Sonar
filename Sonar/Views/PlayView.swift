import SwiftUI
import SwiftData

struct PlayView: View {
    @State private var userAlbums: [Album] = []
    @State private var isLoadingAlbums = true
    
    @State private var userPlaylists: [Playlist] = []
    @State private var isLoadingPlaylists = true

    @State private var showUserAlbums = true
    @State private var showUserPlaylists = true
    @State private var showFavorites = true
    @State private var showSearchResults = false
    
    @State private var triggerReset = false
    
    @Environment(\.modelContext) private var context
    @Query var favAlbums: [FavoriteAlbum]
    @Query var favPlaylists: [FavoritePlaylist]
    
    @State private var favoriteAlbums: [Album] = []
    @State private var favoritePlaylists: [Playlist] = []
    @State private var isLoadingFavorites = true
    
    var isMultiplayer = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                List {
                    if !isMultiplayer {
                        CollapsibleSectionView(title: "Favorites", isLoading: $isLoadingFavorites, albums: $favoriteAlbums, playlists: $favoritePlaylists, isExpanded: $showFavorites, isMultiplayer: isMultiplayer)
                    } else {
                        CollapsibleSectionView(title: "Favorites", isLoading: $isLoadingFavorites, albums: $favoriteAlbums, isExpanded: $showFavorites, isMultiplayer: isMultiplayer)
                    }
                    CollapsibleSectionView(title: "Saved Albums", isLoading: $isLoadingAlbums, albums: $userAlbums, isExpanded: $showUserAlbums, isMultiplayer: isMultiplayer)
                    if !isMultiplayer {
                        CollapsibleSectionView(title: "Saved Playlists", isLoading: $isLoadingPlaylists, playlists: $userPlaylists, isExpanded: $showUserPlaylists, isMultiplayer: isMultiplayer)
                    }
                }
                .padding(.top, 80)
                .disabled(showSearchResults)
                
                AlbumSearchView(showSearchResults: $showSearchResults, triggerReset: $triggerReset, isMultiplayer: isMultiplayer)
                    .onAppear {
                        triggerReset.toggle()
                    }
            }
            .task {
                await loadPlaylists()
                await loadAlbums()
                await loadFavorites()
            }
            .onChange(of: favPlaylists.map(\.id)) {
                Task {
                    await loadFavPlaylists()
                }
            }
            .onChange(of: favAlbums.map(\.id)) {
                Task {
                    await loadFavAlbums()
                }
            }
        }
    }
    
    private func loadAlbums() async {
        do {
            if let url = URL(string: "https://api.spotify.com/v1/me/albums?limit=50") {
                let response: UserAlbumsResponse = try await SpotifyAuthManager.shared.fetch(url)
                userAlbums = response.items.map { $0.album }
            }
        } catch {
            print("Failed to load albums: \(error.localizedDescription)")
        }
        isLoadingAlbums = false
    }
    
    private func loadPlaylists() async {
        do {
            if let url = URL(string: "https://api.spotify.com/v1/me/playlists?limit=50") {
                let response: UserPlaylistsResponse = try await SpotifyAuthManager.shared.fetch(url)
                userPlaylists = response.items
            }

        } catch {
            print("Failed to load playlists: \(error.localizedDescription)")
        }
        isLoadingPlaylists = false
    }
    
    private func loadFavorites() async {
        await loadFavAlbums()
        await loadFavPlaylists()
        isLoadingFavorites = false
    }
    
    private func loadFavAlbums() async {
        favoriteAlbums.removeAll { album in
            !favAlbums.contains(where: { $0.id == album.id })
        }
        
        for album in favAlbums {
            if let favAlbum = await getAlbumById(album.id) {
                if !favoriteAlbums.contains(where: { $0.id == favAlbum.id }) {
                    favoriteAlbums.append(favAlbum)
                }
            }
        }
    }
    private func loadFavPlaylists() async {
        favoritePlaylists.removeAll { playlist in
            !favPlaylists.contains(where: { $0.id == playlist.id })
        }
        for playlist in favPlaylists {
            if let favPlaylist = await getPlaylistById(playlist.id) {
                if !favoritePlaylists.contains(where: { $0.id == favPlaylist.id }) {
                    favoritePlaylists.append(favPlaylist)
                }
            }
        }
    }
    
}

#Preview {
    PlayView()
}
