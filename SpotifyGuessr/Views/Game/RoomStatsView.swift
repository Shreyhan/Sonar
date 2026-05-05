//
//  RoomStatsView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/20/26.
//

import SwiftUI
import SwiftData
import Firebase
import FirebaseFirestore

struct RoomStatsView: View {
    var playedTracks: [Track]
    var times: [Double]
    var roundResults: [Bool]
    var score: Int
    var correctGuesses: Int
    var streak: Int
    
    @State var room: GameRoom
    @State private var roomListener: ListenerRegistration?
    @Binding var allGamesOver: Bool
    @Binding var userId: String
    @State var players: [RoomPlayer] = []
    @Environment(\.modelContext) var context
    
    var body: some View {
        VStack(spacing: 16) {
            VStack {
                Text(players.first?.id == userId && allGamesOver ? "You Win!" : "Game Over!")
                    .padding(.top, 25)
                    .foregroundStyle(players.first?.id == userId && allGamesOver ? Color.green.opacity(0.9) : Color.red.opacity(0.9))
                    .font(.largeTitle)
                    .bold()
                Text("Score: \(score)")
                    .bold()
            }
            .padding()
            HStack(spacing: 0) {
                VStack(alignment: .center) {
                    Text("Avg Time")
                    Text("\(arrayAverage(times), specifier: "%.2f")")
                        .bold()
                        .font(.title)
                }
                .padding()
                Divider()
                    .frame(height: 50)
                VStack(alignment: .center) {
                    Text("Position")
                    Text("\((players.firstIndex(where: { $0.id == userId }) ?? -1) + 1)")
                        .bold()
                        .font(.title)
                }
                .padding()
                Divider()
                    .frame(height: 50)
                VStack(alignment: .center) {
                    Text("Accuracy")
                    Text("\(playedTracks.isEmpty ? 0.0 : (Double(correctGuesses * 100) / Double(playedTracks.count)), specifier: "%.2f")%")
                        .bold()
                        .font(.title)
                }
                .padding()
                
            }
            .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 25))
            
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 5) {
                    ForEach(players) { player in
                        HStack {
                            if let imageString = player.user.images.first {
                                AsyncImage(url: URL(string: imageString.url)) { image in
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 40, height: 40)
                                        .glassEffect(.clear.interactive(), in: Circle())
                                        .clipped()
                                        .clipShape(Circle())
                                } placeholder: {
                                    ProgressView()
                                }
                            }
                            VStack(alignment: .leading) {
                                HStack {
                                    Text(player.user.displayName)
                                        .font(.body)
                                    if player.user.id == userId {
                                        Text("YOU")
                                            .foregroundStyle(.black)
                                            .padding(.vertical, 5)
                                            .padding(.horizontal, 8)
                                            .glassEffect(.clear.tint(Color.accentColor.opacity(0.5)).interactive(), in: RoundedRectangle(cornerRadius: 15))
                                    }
                                }
                                
                                HStack {
                                    Text("\(player.averageGuessTime, specifier: "%.2f")s")
                                        .foregroundStyle(Color.accentColor)
                                    Text("avg")
                                }
                            }
                            Spacer()
                            if player.currentRound < room.maxRounds {
                                Text("Still Playing")
                                    .foregroundStyle(.black)
                                    .padding(.vertical, 5)
                                    .padding(.horizontal, 8)
                                    .glassEffect(.clear.tint(Color.gray).interactive(), in: RoundedRectangle(cornerRadius: 15))
                            }
                            Text(String(player.score))
                                .bold()
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical)
                        .frame(height: 75)
                        .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
            .padding()
        }
        .task {
            createRoomListener()
        }
        .onDisappear {
            roomListener?.remove()
        }
    }
    
    func createRoomListener() {
        guard let roomId = room.id else { return }
        roomListener = Firestore.firestore()
            .collection("rooms")
            .document(roomId)
            .addSnapshotListener { snapshot, error in
                guard let snapshot, error == nil else { return }
                
                guard let updatedRoom = try? snapshot.data(as: GameRoom.self) else { return }
                
                players = updatedRoom.players.sorted(by: { $0.score > $1.score })
                self.room = updatedRoom
            }
    }
}

#Preview {
    let host = User(displayName: "IamTheHost", externalUrls: ExternalUrls(spotify: ""), href: "", id: "1234", images: [], type: "", uri: "")
    let user2 = User(displayName: "Player 2", externalUrls: ExternalUrls(spotify: ""), href: "", id: "yes", images: [SpotifyImage(url: "https://i.scdn.co/image/ab6775700000ee85c5db0b214850d2c4f36c8237", height: 300, width: 300)], type: "", uri: "")
    
    let hostPlayer = RoomPlayer(user: host, currentRound: 0, score: 0, averageGuessTime: 0.0)
    let randomPlayer = RoomPlayer(user: user2, currentRound: 0, score: 0, averageGuessTime: 0.0)
    let players = [hostPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer]
    
    RoomStatsView(playedTracks: testTracks, times: [3.76, 4.42, 8.12], roundResults: [true, false, true], score: 2, correctGuesses: 4, streak: 50, room: GameRoom(roomCode: "", gameSeed: 0, albumId: "", gameState: GameState.finished, gameMode: GameMode.freeResponse, maxRounds: 5, hostId: "yes", players: players), allGamesOver: .constant(false),  userId: .constant("yes"), players: players)
}
