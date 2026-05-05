import SwiftUI
import SwiftData
import Firebase
import FirebaseFirestore

struct GameStatsView: View {
    var playedTracks: [Track]
    var times: [Double]
    var roundResults: [Bool]
    var showArtists: Bool = true
    var score: Int
    var correctGuesses: Int
    @State var streak: Int = 0
    @Binding var gameOver: Bool
    @Binding var playAgain: Bool
    
    @State var room: GameRoom?
    @State var userId: String = ""
    @State private var showRoomStats = true
    @State private var roomListener: ListenerRegistration?
    @State var allGamesOver = false
    @Environment(\.modelContext) var context
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            if let room {
                VStack {
                    if showRoomStats {
                        RoomStatsView(playedTracks: playedTracks, times: times, roundResults: roundResults, score: score, correctGuesses: correctGuesses, streak: streak, room: room, allGamesOver: $allGamesOver, userId: $userId)
                    } else {
                        UserStatsView(playedTracks: playedTracks, times: times, roundResults: roundResults, showArtists: false, score: score, correctGuesses: correctGuesses, streak: streak)
                    }
                }
            } else {
                UserStatsView(playedTracks: playedTracks, times: times, roundResults: roundResults, showArtists: true, score: score, correctGuesses: correctGuesses, streak: streak)
            }
            
            VStack {
                Spacer()
                if room != nil {
                    Picker("Stats View", selection: $showRoomStats) {
                        Text("Room stats").tag(true)
                        Text("Your stats").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                }
                HStack {
                    Button("Play Again") {
                        playAgain = true
                        gameOver = false
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .foregroundStyle(Color.white)
                    .glassEffect(.clear.tint(Color.accentColor.opacity(0.8)).interactive())
                    .disabled(room != nil && !allGamesOver)
                    Button("Home") {
                        gameOver = false
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .foregroundStyle(Color.white)
                    .glassEffect(.clear.tint(Color.accentColor.opacity(0.8)).interactive())
                    .disabled(room != nil && !allGamesOver)
                }
                .padding()
            }
        }
        .task {
            if let user = await getUser() {
                let stats = getUserStats(for: user, in: context)
                userId = user.id
                streak = stats.currentStreak
            }
            
            createRoomListener()
        }
        .onDisappear {
            roomListener?.remove()
        }
    }
    
    func createRoomListener() {
        guard let gameRoom = room, let roomId = gameRoom.id else { return }
        roomListener = Firestore.firestore()
            .collection("rooms")
            .document(roomId)
            .addSnapshotListener { snapshot, error in
                guard let snapshot, error == nil else { return }
                
                guard let updatedRoom = try? snapshot.data(as: GameRoom.self) else { return }
                
                if updatedRoom.players.allSatisfy({ $0.currentRound >= updatedRoom.maxRounds }) {
                    Task {
                        try? await updateGameState(room: updatedRoom, state: .finished)
                    }
                }
                
                if updatedRoom.gameState != .playing {
                    allGamesOver = true
                } else {
                    allGamesOver = false
                }
                self.room = updatedRoom
            }
    }
}

#Preview {
    GameStatsView(playedTracks: testTracks, times: [3.76, 4.42, 8.12], roundResults: [true, false, true], score: 2, correctGuesses: 4, gameOver: .constant(true), playAgain: .constant(false), room: GameRoom(id: "", roomCode: "", gameSeed: 0, albumId: "", gameState: GameState.playing, gameMode: GameMode.freeResponse, maxRounds: 0, hostId: "", players: []), userId: "")
}
