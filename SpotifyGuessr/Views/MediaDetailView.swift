import SwiftUI

struct MediaDetailView: View {
    let source: any MediaItem

    @State private var tracks: [Track] = []
    @State private var isLoading = true
    @State private var gameMode: GameMode = .multipleChoice
    @State private var numberOfRounds = 5
    @State private var navigateToGame = false
    
    var isMultiplayer: Bool
    
    var spotifyAuth = SpotifyAuthManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                CoverImageView(
                    urlString: source.mediaImages.first?.url,
                    placeholderIcon: source.placeholderIcon
                )

                VStack(spacing: 4) {
                    Text(source.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)

                    Text(source.owners)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("\(source.totalTracks) tracks")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal)

                Divider()

                TrackListView(
                    tracks: Array(tracks.prefix(5)),
                    isLoading: isLoading,
                    showArtists: source.isPlaylist
                )

                if tracks.count > 5 {
                    NavigationLink {
                        ScrollView {
                            TrackListView(
                                tracks: tracks,
                                isLoading: false,
                                showArtists: source.isPlaylist
                            )
                        }
                        .navigationTitle("Tracks")
                        .navigationBarTitleDisplayMode(.inline)
                    } label: {
                        Text("See all \(tracks.count) tracks")
                            .font(.subheadline)
                            .foregroundStyle(.blue)
                    }
                }

                Divider()
                
                // i lowk think it looks better without the title but we can add back if we want it
//                VStack(alignment: .leading, spacing: 0) {
//                    Text("Game Settings")
//                        .font(.headline)
//                        .padding(.horizontal)
                    
                    GameSettingsView(
                        gameMode: $gameMode,
                        numberOfRounds: $numberOfRounds,
                        disableButtons: false,
                        numTracks: tracks.count
                    )
//                }
                
                if isMultiplayer {
                    NavigationLink {
                        CreateRoomView(albumId: source.id)
                    } label: {
                        HStack {
                            Image(systemName: "person.2.fill")
                            Text("Create room with album")
                        }
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .glassEffect(.clear.tint(numberOfRounds <= 0 ? Color.gray : Color.accentColor).interactive(), in: RoundedRectangle(cornerRadius: 12))
                            .padding([.horizontal, .bottom])
                        
                    }
                } else {
                    Button {
                        if spotifyAuth.isConnected {
                            navigateToGame = true
                        } else {
                            spotifyAuth.reconnect()
                        }
                    } label: {
                        Text("Play")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .glassEffect(.clear.tint(numberOfRounds <= 0 ? Color.gray : Color.accentColor).interactive(), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(numberOfRounds <= 0)
                    .padding([.horizontal, .bottom])

                }
            }
            .padding(.top)
        }
        .navigationTitle(source.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $navigateToGame) {
            GameView(
                title: source.name,
                imageURL: source.mediaImages.first?.url,
                allTracks: tracks,
                roundsPerGame: numberOfRounds,
                gameMode: gameMode,
                blurCoverImage: source.isPlaylist,
                mediaSource: source
            )
        }
        .onChange(of: spotifyAuth.isConnected) {
            if spotifyAuth.isConnected && !navigateToGame {
                navigateToGame = true
            }
        }
        .task {
            isLoading = true
            tracks = await getTracks(source)
            isLoading = false
        }
    }
}

#Preview("Playlist") {
    NavigationStack {
        MediaDetailView(source: testPlaylist, isMultiplayer: false)
    }
}

#Preview("Album") {
    NavigationStack {
        MediaDetailView(source: testAlbum, isMultiplayer: false)
    }
}
