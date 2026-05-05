//
//  CreateRoomView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/17/26.
//

import SwiftUI

struct CreateRoomView: View {
    @State var room: GameRoom?
    @State var albumId: String = ""
    @State var goToLobby = false
    @State var isLoading = false
    @State var showError = false
    @State var showJoinSheet = false
    @State var showChooseAlbum = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                VStack {
                    Text("Multiplayer")
                    VStack(spacing: 25) {
                        Button {
                            showChooseAlbum = true
                        } label: {
                            HStack {
                                Image(systemName: "plus")
                                Text("Create Room")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding()
                        .disabled(isLoading || showError)
                        .glassEffect(.clear.tint(Color.accentColor).interactive(!(isLoading || showError)), in: RoundedRectangle(cornerRadius: 10))
                        
                        Button {
                            showJoinSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "person.2.fill")
                                Text("Join Room")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding()
                        .disabled(isLoading || showError)
                        .glassEffect(.clear.tint(Color.gray).interactive(!(isLoading || showError)), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .padding()
                    .foregroundStyle(Color.white)
                    .navigationDestination(isPresented: $goToLobby) {
                        if let room {
                            GameLobbyView(room: room)
                        }
                    }
                }
                .sheet(isPresented: $showJoinSheet) {
                    JoinRoomView(isPresented: $showJoinSheet, room: $room, roomDoesNotExist: $showError, goToLobby: $goToLobby)
                        .presentationBackground(.clear)
                        .presentationDetents([.medium, .large])
                }
                .navigationDestination(isPresented: $showChooseAlbum) {
                    PlayView(isMultiplayer: true)
                }
                .onAppear {
                    guard !albumId.isEmpty else { return }
                    Task {
                        isLoading = true
                        room = try await createNewRoom(albumId: albumId)
                        if room != nil {
                            goToLobby = true
                            isLoading = false
                        }
                    }
                }
                if isLoading {
                    VStack {
                        Text("Creating room")
                        ProgressView()
                            .tint(Color.accentColor)
                    }
                    .frame(width: 150, height: 150)
                    .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 10))
                }
                
                if showError {
                    VStack(spacing: 20) {
                        Image(systemName: "multiply")
                            .foregroundStyle(Color.red)
                            .scaleEffect(2)
                        Text("Invalid Code")
                    }
                    .frame(width: 150, height: 150)
                    .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 10))
                    .transition(.opacity)
                }
            }
            
        }
    }
}

#Preview {
    CreateRoomView(albumId: "")
}

#Preview("loading game") {
    CreateRoomView(albumId: "", isLoading: true)
}

#Preview("room code invalid") {
    CreateRoomView(albumId: "", showError: true)
}
