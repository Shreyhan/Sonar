//
//  ItemListView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/14/26.
//

import SwiftUI
import SwiftData

struct ItemListView: View {
    @Environment(\.modelContext) private var context
    @Query var favAlbums: [FavoriteAlbum]
    @Query var favPlaylists: [FavoritePlaylist]
    
    @Binding var albums: [Album]
    @Binding var playlists: [Playlist]
    
    var isMultiplayer: Bool
    
    init(albums: Binding<[Album]> = .constant([]), playlists: Binding<[Playlist]> = .constant([]), isMultiplayer: Bool) {
        self._albums = albums
        self._playlists = playlists
        self.isMultiplayer = isMultiplayer
    }
    
    var body: some View {
        ForEach(albums) { album in
            NavigationLink(destination: MediaDetailView(source: album, isMultiplayer: isMultiplayer)) {
                CardView(source: album)
                    .padding(5)
                    .disabled(SpotifyAuthManager.shared.isConnected == false)
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button(isFavorited(album) ? "Unfavorite" : "Favorite", systemImage: isFavorited(album) ? "star.slash" : "star.fill") {
                            favoriteAlbum(album)
                        }
                        .tint(isFavorited(album) ? .gray : .yellow)
                    }
            }
            .buttonStyle(.plain)
        }
        ForEach(playlists) { playlist in
            NavigationLink(destination: MediaDetailView(source: playlist, isMultiplayer: isMultiplayer)) {
                CardView(source: playlist)
                    .padding(5)
                    .disabled(SpotifyAuthManager.shared.isConnected == false)
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button(isFavorited(playlist) ? "Unfavorite" : "Favorite", systemImage: isFavorited(playlist) ? "star.slash" : "star.fill") {
                            favoritePlaylist(playlist)
                        }
                        .tint(isFavorited(playlist) ? .gray : .yellow)
                    }
                
            }
            .buttonStyle(.plain)
        }
    }
    
    private func favorite(_ source: any MediaItem) {
        if let playlist = source as? Playlist {
            favoritePlaylist(playlist)
        } else if let album = source as? Album {
            favoriteAlbum(album)
        }
    }
    
    private func isFavorited(_ source: any MediaItem) -> Bool {
        if let album = source as? Album {
            return favAlbums.contains { $0.id == album.id }
        } else if let playlist = source as? Playlist {
            return favPlaylists.contains { $0.id == playlist.id }
        }
        return false
    }
    
    private func favoriteAlbum(_ album: Album) {
        if let existing = favAlbums.first(where: { $0.id == album.id }) {
            context.delete(existing)
//            favoriteAlbums.removeAll(where: { $0.id == album.id })
        } else {
            context.insert(FavoriteAlbum(id: album.id))
//            favoriteAlbums.append(album)
        }
    }
    
    private func favoritePlaylist(_ playlist: Playlist) {
        if let existing = favPlaylists.first(where: { $0.id == playlist.id }) {
            context.delete(existing)
//            favoritePlaylists.removeAll(where: { $0.id == playlist.id })
        } else {
            context.insert(FavoritePlaylist(id: playlist.id))
//            favoritePlaylists.append(playlist)
        }
    }
}

//
//#Preview {
//    ItemListView()
//}
