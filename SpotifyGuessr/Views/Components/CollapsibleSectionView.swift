//
//  CollapsibleSectionView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 3/30/26.
//

import SwiftUI

struct CollapsibleSectionView: View {
    let title: String
    @Binding var isLoading: Bool
    @Binding var albums: [Album]
    @Binding var playlists: [Playlist]
    @Binding var isExpanded: Bool
    
    var isMultiplayer: Bool
    
    init(title: String, isLoading: Binding<Bool>, albums: Binding<[Album]> = .constant([]), playlists: Binding<[Playlist]> = .constant([]), isExpanded: Binding<Bool>, isMultiplayer: Bool) {
        self.title = title
        self._isLoading = isLoading
        self._isExpanded = isExpanded
        self._albums = albums
        self._playlists = playlists
        self.isMultiplayer = isMultiplayer
    }
    
    var body: some View {
        Section {
            if isExpanded {
                if isLoading {
                    ProgressView("Loading \(title.lowercased())...")
                } else if albums.isEmpty && playlists.isEmpty {
                    Text("No \(title.lowercased()) found")
                        .foregroundStyle(.secondary)
                } else {
                    ItemListView(albums: $albums, playlists: $playlists, isMultiplayer: isMultiplayer)
                }
            }
        } header: {
            HStack {
                Text(title)
                    .font(.headline)
                
                Spacer()
                
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
            }
            .foregroundStyle(Color.accentColor)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation {
                    isExpanded.toggle()
                }
            }
        }
    }
}

#Preview {
    CollapsibleSectionView(title: "ALbums", isLoading: .constant(false), isExpanded: .constant(true), isMultiplayer: false)
}
