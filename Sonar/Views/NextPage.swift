import SwiftUI
import SwiftData

struct NextPage: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RecentGame.playedAt, order: .reverse) private var recentGames: [RecentGame]

    @State private var user: User?
    @State private var stats: UserStatistics?
    @State private var recentAlbums: [Album] = []
    @State private var recentPlaylists: [Playlist] = []
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let user {
                        HStack(spacing: 14) {
                            if let imageString = user.images.first {
                                AsyncImage(url: URL(string: imageString.url)) { image in
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 60, height: 60)
                                        .clipShape(Circle())
                                        .glassEffect(.clear.interactive(), in: Circle())
                                } placeholder: {
                                    ProgressView()
                                        .frame(width: 60, height: 60)
                                }
                            }
                            Text("Get guessin', \(user.displayName)!")
                                .font(.title2.bold())
                            Spacer()
                        }
                        .padding(.horizontal)
                    }

                    // MARK: - Quick Stats
                    if let stats {
                        VStack(spacing: 10) {
                            HStack {
                                StatPanelView(image: "flame.fill", stat: "Streak", value: stats.currentStreak)
                                StatPanelView(image: "star.fill", stat: "Perfects", value: stats.perfectWins)
                            }
                            HStack {
                                StatPanelView(image: "checkmark.circle.fill", stat: "Wins", value: stats.singleplayerWins)
                                StatPanelView(image: "hourglass", stat: "Avg Time", value: arrayAverage(stats.averageTimes))
                            }
                        }
                    }

                    // MARK: - Recent Albums
                    if !recentAlbums.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recent Albums")
                                .font(.title2.bold())
                                .padding(.horizontal)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(recentAlbums) { album in
                                        NavigationLink(destination: MediaDetailView(source: album, isMultiplayer: false)) {
                                            VStack(alignment: .leading, spacing: 6) {
                                                if let urlString = album.images.first?.url,
                                                   let url = URL(string: urlString) {
                                                    AsyncImage(url: url) { image in
                                                        image
                                                            .resizable()
                                                            .scaledToFill()
                                                            .frame(width: 140, height: 140)
                                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                                    } placeholder: {
                                                        RoundedRectangle(cornerRadius: 12)
                                                            .fill(.ultraThinMaterial)
                                                            .frame(width: 140, height: 140)
                                                            .overlay { ProgressView() }
                                                    }
                                                }
                                                Text(album.name)
                                                    .font(.caption.bold())
                                                    .lineLimit(1)
                                                Text(album.artists.displayNames)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                            .frame(width: 140)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    // MARK: - Recent Playlists
                    if !recentPlaylists.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recent Playlists")
                                .font(.title2.bold())
                                .padding(.horizontal)

                            VStack(spacing: 8) {
                                ForEach(recentPlaylists) { playlist in
                                    NavigationLink(destination: MediaDetailView(source: playlist, isMultiplayer: false)) {
                                        CardView(source: playlist)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding()
                            .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
                            .padding(.horizontal)
                        }
                    }

                    // MARK: - Empty State
                    if !isLoading && recentAlbums.isEmpty && recentPlaylists.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "music.note.list")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text("No recent games yet")
                                .font(.headline)
                            Text("Play a game from the Play tab to see your recent activity here!")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .padding(.top, 20)
                    }

                    if isLoading {
                        ProgressView("Loading...")
                            .padding(.top, 40)
                    }
                }
                .padding(.top)
                .padding(.bottom, 20)
            }
        }
        .task {
            guard user == nil else { return }
            guard let fetchedUser = await getUser() else {
                isLoading = false
                return
            }
            self.user = fetchedUser
            self.stats = getUserStats(for: fetchedUser, in: context)
            await refreshRecentMedia()
            isLoading = false
        }
        .onChange(of: recentGames.count) {
            Task { await refreshRecentMedia() }
        }
    }

    private func refreshRecentMedia() async {
        var newAlbums: [Album] = []
        var newPlaylists: [Playlist] = []
        var seenAlbums = Set<String>()
        var seenPlaylists = Set<String>()

        for game in recentGames {
            if !game.isPlaylist && !seenAlbums.contains(game.mediaId) && seenAlbums.count < 5 {
                seenAlbums.insert(game.mediaId)
                if let existing = recentAlbums.first(where: { $0.id == game.mediaId }) {
                    newAlbums.append(existing)
                } else if let album = await getAlbumById(game.mediaId) {
                    newAlbums.append(album)
                }
            } else if game.isPlaylist && !seenPlaylists.contains(game.mediaId) && seenPlaylists.count < 5 {
                seenPlaylists.insert(game.mediaId)
                if let existing = recentPlaylists.first(where: { $0.id == game.mediaId }) {
                    newPlaylists.append(existing)
                } else if let playlist = await getPlaylistById(game.mediaId) {
                    newPlaylists.append(playlist)
                }
            }
            if seenAlbums.count >= 5 && seenPlaylists.count >= 5 { break }
        }

        recentAlbums = newAlbums
        recentPlaylists = newPlaylists
    }
}

#Preview {
    NextPage()
        .modelContainer(for: [UserStatistics.self, RecentGame.self])
}
