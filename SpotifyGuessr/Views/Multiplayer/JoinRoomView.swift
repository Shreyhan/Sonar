//
//  JoinRoomView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/17/26.
//

import SwiftUI

struct JoinRoomView: View {
    @Binding var isPresented: Bool
    @State private var code = Array(repeating: "", count: 6)
    @FocusState private var focusedIndex: Int?
    @Binding var room: GameRoom?
    @Binding var roomDoesNotExist: Bool
    @Binding var goToLobby: Bool
    @State var findingRoom = false
    
    var fullCode: String { code.joined() }
    
    var body: some View {
        ZStack {
            VStack {
                Text("Enter Room Code:")
                    .font(.title)
                    .bold()
                    .padding()
                
                HStack(spacing: 10) {
                    ForEach(0..<6, id: \.self) { i in
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .glassEffect(
                                    .clear.tint(focusedIndex == i ? Color.accentColor : Color.white.opacity(0.2)),
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                            
                            Text(code[i])
                                .font(.title.monospaced().bold())
                                .foregroundStyle(.white)
                            
                            TextField("", text: $code[i])
                                .focused($focusedIndex, equals: i)
                                .foregroundStyle(.clear)
                                .onChange(of: code[i]) { old, new in
                                    if new != "" {
                                        code[i] = new.last?.uppercased() ?? "" //overrides old value with most recent (last letter of the string)
                                        focusedIndex = i + 1
                                    } else {
                                        focusedIndex = i - 1
                                    }
                                }
                        }
                        .frame(width: 50, height: 60)
                        .onTapGesture {
                            focusedIndex = i
                        }
                    }
                }
                
                Button {
                    Task {
                        findingRoom = true
                        if let user = await getUser() {
                            do {
                                room = try await joinRoom(roomCode: fullCode, user: user)
                                isPresented = false
                                goToLobby = true
                            } catch {
                                isPresented = false
                                roomDoesNotExist = true
                                try? await Task.sleep(for: .seconds(1))
                                roomDoesNotExist = false
                            }
                            findingRoom = false
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "person.2.fill")
                        Text("Join Room")
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding()
                .disabled(fullCode.count < 6)
                .glassEffect(
                    .clear.tint(fullCode.count == 6 ? Color.accentColor : Color.gray).interactive(),
                    in: RoundedRectangle(cornerRadius: 10)
                )
                .foregroundStyle(.white)
                .padding()
            }
            .onAppear { focusedIndex = 0 }
            
            if findingRoom {
                VStack {
                    Text("Finding room")
                    ProgressView()
                        .tint(Color.accentColor)
                }
                .frame(width: 150, height: 150)
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 10))
            }
            
        }
    }
}
//
//#Preview {
//    JoinRoomView(isPresented: .constant(true), room: .constant(GameRoom(roomCode: "", gameState: GameState.waiting, currentRound: 0, maxRounds: 0, hostId: "", players: [])),)
//}
