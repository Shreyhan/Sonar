import SwiftUI
import SwiftData

struct ProfilePage: View {
    @Environment(\.modelContext) private var context
    @Query private var allUserStats: [UserStatistics]
    
    @State var user: User? = nil
    @State var stats: UserStatistics? = nil
    @State var accuracy: Double = 0
    @State private var fastestAlbum: Album? = nil
    @State private var fastestPlaylist: Playlist? = nil
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    if let user {
                        VStack(spacing: 5) {
                            if let imageString = user.images.first {
                                AsyncImage(url: URL(string: imageString.url)) { image in
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 100, height: 100)
                                        .glassEffect(.clear.interactive(), in: Circle())
                                        .clipped()
                                        .clipShape(Circle())
                                } placeholder: {
                                    ProgressView()
                                }
                            } else {
                                Image("defaultImage")
                                    .resizable()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                            }
                            Text(user.displayName)
                                .bold()
                                .font(.largeTitle)
                            Text("\(accuracy, specifier: "%.1f")% accuracy")
                                .padding(12)
                                .glassEffect(.clear.tint(Color.accentColor.opacity(0.5)).interactive())
                                .shadow(color: .accentColor, radius: 5)
                                .padding(.bottom)
                        }
                    }
                    
                    if let stats {
                        VStack {
                            HStack {
                                StatPanelView(image: "gamecontroller.fill", stat: "Games", value: stats.correctGuesses + stats.incorrectGuesses)
                                StatPanelView(image: "star.fill", stat: "Perfects", value: stats.perfectWins)
                            }
                            HStack {
                                StatPanelView(image: "checkmark.circle.fill", stat: "Wins", value: stats.correctGuesses)
                                StatPanelView(image: "hourglass", stat: "Average time", value: arrayAverage(stats.averageTimes))
                            }
                            HStack {
                                StatPanelView(image: "flame.fill", stat: "Streak", value: stats.currentStreak)
                                StatPanelView(image: "crown.fill", stat: "Best streak", value: stats.bestStreak)
                            }
//                            HStack {
//                                StatPanelView(image: "hourglass", stat: "Average time", value: arrayAverage(stats.averageTimes))
//                                RoundedRectangle(cornerRadius: 20)
//                                    .foregroundStyle(Color.clear)
//                                    .background(Color.clear)
//                                    .frame(width: 125, height: 50)
//                                    .padding(20)
//                                    .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
//                            }
                        }
                        .padding(.bottom)
                        
                        VStack(spacing: 15) {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text("Fastest Album:")
                                        .bold()
                                        .foregroundStyle(Color.accentColor)
                                        .font(.subheadline)
                                        .padding(.leading, 5)
                                    Spacer()
                                    if stats.fastestAlbumTime != .infinity {
                                        Text("\(stats.fastestAlbumTime, specifier: "%.2f")s")
                                            .foregroundStyle(Color.gray)
                                            .font(.caption)
                                            .padding(.trailing, 10)
                                    }
                                }
                                if let album = fastestAlbum {
                                    NavigationLink(destination: MediaDetailView(source: album, isMultiplayer: false)) {
                                        CardView(source: album)
                                            .padding()
                                            .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
                                    }
                                    .buttonStyle(.plain)
                                }
                                else {
                                    ZStack(alignment: .center) {
                                        RoundedRectangle(cornerRadius: 20)
                                            .frame(height: 100)
                                            .padding()
                                            .foregroundStyle(Color.clear)
                                        Text("No album played")
                                            .bold()
                                            .foregroundStyle(Color.red)
                                    }
                                    .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text("Fastest Playlist:")
                                        .bold()
                                        .foregroundStyle(Color.accentColor)
                                        .font(.subheadline)
                                        .padding(.leading, 5)
                                    Spacer()
                                    if stats.fastestPlaylistTime != .infinity {
                                        Text("\(stats.fastestPlaylistTime, specifier: "%.2f")s")
                                            .foregroundStyle(Color.gray)
                                            .font(.caption)
                                            .padding(.trailing, 10)
                                    }
                                }
                                if let playlist = fastestPlaylist {
                                    NavigationLink(destination: MediaDetailView(source: playlist, isMultiplayer: false)) {
                                        CardView(source: playlist)
                                            .padding()
                                            .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
                                    }
                                    .buttonStyle(.plain)
                                }
                                else {
                                    ZStack(alignment: .center) {
                                        RoundedRectangle(cornerRadius: 20)
                                            .frame(height: 100)
                                            .padding()
                                            .foregroundStyle(Color.clear)
                                        Text("No playlist played")
                                            .bold()
                                            .foregroundStyle(Color.red)
                                    }
                                    .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
                                }
                            }
                        }
                        .padding(.horizontal, 25)
                    }
                    else {
                        ProgressView("Loading profile...")
                    }
                    Spacer()
                }
            }
        }
        .onAppear {
            Task {
                guard let fetchedUser = await getUser() else { return }
                self.user = fetchedUser
                let stats = getUserStats(for: fetchedUser, in: self.context)
                self.stats = stats
                
                let total = Double(stats.correctGuesses + stats.incorrectGuesses)
                accuracy = total > 0 ? (Double(stats.correctGuesses) / total) * 100 : 0
                
                if let albumId = stats.fastestAlbum {
                    self.fastestAlbum = await getAlbumById(albumId)
                }
                if let playlistId = stats.fastestPlaylist {
                    self.fastestPlaylist = await getPlaylistById(playlistId)
                }
            }
        }
    }
}

#Preview {
    let user = User(displayName: "Shrey87", externalUrls: ExternalUrls(spotify: ""), href: "", id: "12345", images: [], type: "", uri: "")
    let stats: UserStatistics = {
        let s = getNewStats(user)
        s.fastestAlbumTime = 5.6366453252323523532532
        return s
    }()
    ProfilePage(user: user, stats: stats)
        .modelContainer(for: UserStatistics.self)
}
