//
//  GameLobbyView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/17/26.
//

import SwiftUI
import Combine
import Firebase
import FirebaseFirestore

struct GameLobbyView: View {
    @State var room: GameRoom
    @State var user: User?
    @State var album: Album?
    @State var isHost: Bool = false
    @State var numRounds = 5
    @State var gameMode = GameMode.multipleChoice
    @State var showSettings = false
    @State var navigateToGame = false
    @State var copied = false
    @State var tracks: [Track] = []
    
    @State var gameOver = true
    
    var spotifyAuth = SpotifyAuthManager.shared
    
    @State private var roomListener: ListenerRegistration?
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(alignment: .leading) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Room code")
                    .foregroundStyle(.gray)
                HStack {
                    Text(room.roomCode)
                        .font(.system(size: 40, weight: .bold, design: .default))
                        .kerning(10)
                        .foregroundStyle(Color.accentColor)
                    Image(systemName: "document.on.document")
                        .foregroundStyle(Color.gray)
                        .font(.caption)
                }
                .overlay {
                    if copied {
                        VStack(spacing: 0) {
                            Text("Copied to Clipboard")
                                .padding(10)
                                .glassEffect()
                        }
                        .font(.caption)
                        .padding()
                    }
                }
                .animation(.spring, value: copied)
                .onTapGesture {
                    UIPasteboard.general.string = room.roomCode
                    Task {
                        copied = true
                        try? await Task.sleep(for: .seconds(1))
                        copied = false
                    }
                }
            }
            .padding(.horizontal)
            
            VStack(alignment: .leading) {
                Text("Players")
                    .foregroundStyle(.gray)
                
                ScrollView {
                    ForEach(room.players) { roomPlayer in
                        let user = roomPlayer.user
                        HStack {
                            if let imageString = user.images.first {
                                AsyncImage(url: URL(string: imageString.url)) { image in
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 50, height: 50)
                                        .glassEffect(.clear.interactive(), in: Circle())
                                        .clipped()
                                        .clipShape(Circle())
                                } placeholder: {
                                    ProgressView()
                                }
                            }
                            else {
                                Image("defaultImage")
                                    .resizable()
                                    .frame(width: 50, height: 50)
                                    .clipShape(Circle())
                            }
                            Text(user.displayName)
                                .font(.title2)
                                .foregroundStyle(.white)
                                .bold()
                                .padding()
                            
                            Spacer()
                            
                            if user.id == room.hostId {
                                Text("HOST")
                                    .foregroundStyle(.black)
                                    .padding(10)
                                    .glassEffect(.clear.tint(Color.accentColor).interactive(), in: RoundedRectangle(cornerRadius: 15))
                            }
                        }
                        .padding()
                        .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
                    }
                }
                
            }
            .padding()
            
            
            Spacer()
            VStack(alignment: .leading) {
                Button {
                    withAnimation {
                        showSettings.toggle()
                    }
                } label: {
                    HStack {
                        Text("Settings")
                        Spacer()
                        Image(systemName: showSettings ? "chevron.down" : "chevron.right")
                    }
                    .bold()
                    .padding([.horizontal, .bottom])
                }
                if let album, showSettings {
                    VStack {
                        VStack(alignment: .leading) {
                            Text("Album")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)
                                CardView(source: album)
                                    .padding()
                                    .glassEffect(.clear.interactive(isHost), in: RoundedRectangle(cornerRadius: 20))
                                    .padding(.horizontal)
                        }
                        GameSettingsView(gameMode: $gameMode, numberOfRounds: $numRounds, disableButtons: !isHost, numTracks: album.totalTracks)
                    }
                }
            }
            
            Button {
                Task {
                    room.gameState = .playing
                    Task {
                        try await updateGameState(room: room, state: room.gameState)
                    }
                }
                
            } label: {
                HStack {
                    Image(systemName: isHost ? "play.fill" : "")
                    Text(isHost ? "Start Game" : "Waiting for host to start the game")
                        .bold()
                }
                .frame(maxWidth: .infinity)
            }
            .padding()
            .glassEffect(.clear.tint(isHost ? Color.green.opacity(0.8) : Color.gray.opacity(0.3)).interactive(isHost), in: RoundedRectangle(cornerRadius: 10))
            .foregroundStyle(.white)
            .disabled(!isHost || !gameOver)
            .padding()
            
        }
        //host stuff
        .onChange(of: gameMode) {
            room.gameMode = gameMode
            Task {
                try await updateGameRoom(room: room)
            }
            
        }
        .onChange(of: numRounds) {
            room.maxRounds = numRounds
            Task {
                try await updateGameRoom(room: room)
            }
        }
        .onChange(of: spotifyAuth.isConnected) {
            if spotifyAuth.isConnected && !navigateToGame {
                navigateToGame = true
            }
        }
        .navigationDestination(isPresented: $navigateToGame) {
            if let album {
                GameView(
                    title: album.name,
                    imageURL: album.mediaImages.first?.url,
                    allTracks: tracks,
                    roundsPerGame: room.maxRounds,
                    gameMode: room.gameMode,
                    blurCoverImage: album.isPlaylist,
                    mediaSource: album,
                    userId: user?.id ?? "",
                    room: room,
                    gameSeed: room.gameSeed,
                )
            }
        }
        .task {
            if user == nil {
                if let user = await getUser() {
                    self.user = user
                    isHost = (user.id == room.hostId)
                }
            } else {
                if let user {
                    isHost = (user.id == room.hostId)
                }
            }
            
            if let album = await getAlbumById(room.albumId) {
                self.album = album
                tracks = await getTracks(album)
            }
            
//            gameOver = room.players.allSatisfy { player in
//                player.currentRound >= room.maxRounds
//            }
            
            //            if gameOver {
            room.gameState = .waiting
            room.players = room.players.map { player in
                var updatedPlayer = player
                updatedPlayer.currentRound = 0
                updatedPlayer.score = 0
                updatedPlayer.averageGuessTime = 10000 // firestore cant store .inf
                return updatedPlayer
            }
            room.gameSeed = Int.random(in: 0...Int.max)
            
            do {
                try await updateGameRoom(room: room)
            } catch {
                
            }
            //        }
            
            createRoomListener()
        }
        .onDisappear {
            roomListener?.remove()
            if room.gameState == .waiting {
                guard let userId = user?.id else { return }
                if userId == room.hostId {
                    if let roomId = room.id {
                        Task {
                            try? await deleteRoom(roomId: roomId)
                        }
                    }
                } else {
                    Task {
                        try? await removePlayer(room: room, userId: userId)
                    }
                }
            }
            
        }
        .toolbar(.hidden, for: .tabBar)
    }
    
    
    func createRoomListener() {
        guard let roomId = room.id else { return }
        
        roomListener = Firestore.firestore()
            .collection("rooms")
            .document(roomId)
            .addSnapshotListener { snapshot, error in
                guard let snapshot, error == nil else { return }
                guard snapshot.exists else {
                    dismiss()
                    return
                }
                guard let updatedRoom = try? snapshot.data(as: GameRoom.self) else { return }
                
                room = updatedRoom
                numRounds = updatedRoom.maxRounds
                gameMode = updatedRoom.gameMode
                
                if updatedRoom.gameState == .playing, !navigateToGame {
                    if spotifyAuth.isConnected {
                        navigateToGame = true
                    } else {
                        spotifyAuth.reconnect()
                    }
                }
            }
    }
}

#Preview("Not Host") {
    let host = User(displayName: "IamTheHost", externalUrls: ExternalUrls(spotify: ""), href: "", id: "1234", images: [], type: "", uri: "")
    let user2 = User(displayName: "Player 2", externalUrls: ExternalUrls(spotify: ""), href: "", id: "yes", images: [SpotifyImage(url: "https://i.scdn.co/image/ab6775700000ee85c5db0b214850d2c4f36c8237", height: 300, width: 300)], type: "", uri: "")
    
    let hostPlayer = RoomPlayer(user: host, currentRound: 0, score: 0, averageGuessTime: 0.0)
    let randomPlayer = RoomPlayer(user: user2, currentRound: 0, score: 0, averageGuessTime: 0.0)
    let players = [hostPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer]
    
    
    GameLobbyView(room: GameRoom(roomCode: "ABC123", gameSeed: 0, albumId: "", gameState: GameState.waiting, gameMode: GameMode.freeResponse, maxRounds: 5, hostId: "1234", players: players))
}

#Preview("Host") {
    let host = User(displayName: "IamTheHost", externalUrls: ExternalUrls(spotify: ""), href: "", id: "1234", images: [], type: "", uri: "")
    let user2 = User(displayName: "Player 2", externalUrls: ExternalUrls(spotify: ""), href: "", id: "yes", images: [SpotifyImage(url: "https://i.scdn.co/image/ab6775700000ee85c5db0b214850d2c4f36c8237", height: 300, width: 300)], type: "", uri: "")
    
    let hostPlayer = RoomPlayer(user: host, currentRound: 0, score: 0, averageGuessTime: 0.0)
    let randomPlayer = RoomPlayer(user: user2, currentRound: 0, score: 0, averageGuessTime: 0.0)
    let players = [hostPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer, randomPlayer]
    
    
    GameLobbyView(room: GameRoom(roomCode: "ABC123", gameSeed: 0, albumId: "", gameState: GameState.waiting, gameMode: GameMode.freeResponse, maxRounds: 5, hostId: "1234", players: players))
}
