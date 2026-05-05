//
//  AlbumSearchView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/17/26.
//

import SwiftUI

struct AlbumSearchView: View {
    @State private var searchedAlbums: [Album] = []
    @FocusState private var isFocused
    @Namespace private var search
    @State private var userInput = ""
    @State private var searchTask: Task<Void, Never>? = nil
    
    @Binding var showSearchResults: Bool
    @Binding var triggerReset: Bool
    var isMultiplayer: Bool
    
    private func resetSearch() {
        userInput = ""
        searchTask?.cancel()
        searchedAlbums.removeAll()
        withAnimation {
            showSearchResults = false
        }
        isFocused = false
    }
    
    private func search(_ query: String) async {
        do {
            let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!
            if let url = URL(string: "https://api.spotify.com/v1/search?q=\(encodedQuery)&type=album&limit=50") {
                let response: SearchAlbumsResponse = try await SpotifyAuthManager.shared.fetch(url)
                searchedAlbums = response.albums.items
            }
        } catch {
            print("Failed to search: \(error.localizedDescription)")
        }
        
        guard !userInput.isEmpty else { return }
        
        withAnimation {
            showSearchResults = !searchedAlbums.isEmpty
        }
    }
    
    var body: some View {
        if showSearchResults {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    resetSearch()
                }
        }
        GlassEffectContainer(spacing:0) {
            VStack(spacing:0) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search for an album", text: $userInput)
                        .focused($isFocused)
                        .onSubmit {
                            isFocused = false
                            Task {
                                await search(userInput)
                            }
                        }
                    if showSearchResults {
                        Button("", systemImage: "xmark.circle.fill") {
                            resetSearch()
                        }
                        .foregroundStyle(Color.accentColor)
                        .scaleEffect(1.25)
                    }
                }
                .padding()
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20))
                .glassEffectUnion(id: "search", namespace: search)
                .padding()
                if showSearchResults {
                    List {
                        ItemListView(albums: $searchedAlbums, isMultiplayer: isMultiplayer)
                            .listRowBackground(Color.clear)
                    }
                    .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20))
                    .glassEffectUnion(id: "search", namespace: search)
                    .frame(maxHeight: 500)
                    .padding(.horizontal)
                }
            }
        }
        .onChange(of: userInput) {
            if userInput.isEmpty {
                resetSearch()
            } else {
                searchTask = Task {
                    await search(userInput)
                }
            }
        }
        .onChange(of: triggerReset) {
            resetSearch()
        }
        .onAppear {
            resetSearch()
        }
    }
}

#Preview {
    AlbumSearchView(showSearchResults: .constant(true), triggerReset: .constant(true), isMultiplayer: false)
}
