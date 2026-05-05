//
//  GameRoom.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/16/26.
//
import Firebase
import FirebaseFirestore

enum GameState: String, Codable {
    case waiting
    case playing
    case finished
}

struct GameRoom: Identifiable, Codable, Equatable {
    @DocumentID var id: String?
    var roomCode: String
    var gameSeed: Int
    var albumId: String
    var gameState: GameState
    var gameMode: GameMode
    var maxRounds: Int
    var hostId: String
    var players: [RoomPlayer]
}

struct RoomPlayer: Identifiable, Codable, Equatable {
    var id: String { user.id }
    var user: User
    var currentRound: Int
    var score: Int
    var averageGuessTime: Double
}

func createUniqueCode() async throws -> String {
    let db = Firestore.firestore()
    let characters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    
    for _ in 0..<100 { // try 100 times to get a unique code... shouldnt rlly take that long ngl theres 2.2 billion codes to choose from...
        let code = String((0..<6).map { _ in characters.randomElement()! })
        let snapshot = try await db.collection("rooms")
            .whereField("roomCode", isEqualTo: code)
            .limit(to: 1)
            .getDocuments()
        
        if snapshot.documents.isEmpty {
            return code
        }
    }
    
    throw NSError(domain: "GameRoom", code: 500, userInfo: [
        NSLocalizedDescriptionKey: "Failed to generate unique room code"
    ])
}

func createNewRoom(albumId: String) async throws -> GameRoom {
    guard let user = await getUser() else { throw NSError(domain: "GameRoom",code: 401, userInfo: [
        NSLocalizedDescriptionKey: "Tried to create a room when not logged in"]) }
    
    let db = Firestore.firestore()
    let roomCode = try await createUniqueCode()
    
    let hostPlayer = RoomPlayer(
        user: user,
        currentRound: 1,
        score: 0,
        averageGuessTime: 10000 // cant store .infinity in firestore, using a high enough value should be okay
    )
    
    let room = GameRoom(
        roomCode: roomCode,
        gameSeed: Int.random(in: 0...Int.max),
        albumId: albumId,
        gameState: .waiting,
        gameMode: .multipleChoice,
        maxRounds: 5,
        hostId: user.id,
        players: [hostPlayer]
    )
    
    let docRef = try db.collection("rooms").addDocument(from: room)
    return try await docRef.getDocument(as: GameRoom.self)
}

func joinRoom(roomCode: String, user: User) async throws -> GameRoom {
    let db = Firestore.firestore()
    let snapshot = try await db.collection("rooms")
            .whereField("roomCode", isEqualTo: roomCode)
            .limit(to: 1)
            .getDocuments()
    
    guard let doc = snapshot.documents.first else {
        throw NSError(domain: "GameRoom", code: 404, userInfo: [NSLocalizedDescriptionKey: "Room not found"])
    }
    
    let docRef = db.collection("rooms").document(doc.documentID)
    
    let room = try doc.data(as: GameRoom.self)
    
    if room.players.contains(where: { $0.user.id == user.id }) {
        return room
    }
    
    let player = RoomPlayer(
        user: user,
        currentRound: 1,
        score: 0,
        averageGuessTime: 10000 // cant store .infinity in firestore, using a high enough value should be okay
    )
    
    let encodedPlayer = try Firestore.Encoder().encode(player)
    try await docRef.updateData([
        "players": FieldValue.arrayUnion([encodedPlayer])
    ])
    
    return try await docRef.getDocument(as: GameRoom.self)
}

func updateGameRoom(room: GameRoom) async throws {
    let db = Firestore.firestore()
    
    let snapshot = try await db.collection("rooms")
        .whereField("hostId", isEqualTo: room.hostId)
        .limit(to: 1)
        .getDocuments()
    
    guard let doc = snapshot.documents.first else {
        throw NSError(domain: "GameRoom", code: 404, userInfo: [
            NSLocalizedDescriptionKey: "No room found for hostId: \(room.hostId)"
        ])
    }
    
    try doc.reference.setData(from: room, merge: false)
}

func deleteRoom(roomId: String) async throws {
    let db = Firestore.firestore()
    try await db.collection("rooms").document(roomId).delete()
}

func updatePlayer(room: GameRoom, updatedPlayer: RoomPlayer) async throws {
    let db = Firestore.firestore()
    guard let roomId = room.id else { return }
    let docRef = db.collection("rooms").document(roomId)

    try await db.runTransaction { transaction, errorPointer in
        let newDoc: DocumentSnapshot
        do {
            newDoc = try transaction.getDocument(docRef)
        } catch {
            errorPointer?.pointee = error as NSError
            return
        }
        
        guard var currentRoom = try? newDoc.data(as: GameRoom.self) else {
            errorPointer?.pointee = NSError(domain: "GameRoom", code: 500, userInfo: [
                NSLocalizedDescriptionKey: "Failed to decode GameRoom"
            ])
            return
        }
        
        guard let i = currentRoom.players.firstIndex(where: { $0.user.id == updatedPlayer.user.id }) else { return }
        
        currentRoom.players[i] = updatedPlayer
        
        do {
            try transaction.setData(from: currentRoom, forDocument: docRef, merge: false)
        } catch {
            errorPointer?.pointee = error as NSError
            return
        }
        
        return
    }
}

func updateGameState(room: GameRoom, state: GameState) async throws {
    let db = Firestore.firestore()
    guard let roomId = room.id else { return }
    let docRef = db.collection("rooms").document(roomId)
    
    try await db.runTransaction { transaction, errorPointer in
        let newDoc: DocumentSnapshot
        do {
            newDoc = try transaction.getDocument(docRef)
        } catch {
            errorPointer?.pointee = error as NSError
            return
        }
        
        guard var currentRoom = try? newDoc.data(as: GameRoom.self) else {
            errorPointer?.pointee = NSError(domain: "GameRoom", code: 500, userInfo: [
                NSLocalizedDescriptionKey: "Failed to decode GameRoom"
            ])
            return
        }
        
        currentRoom.gameState = state
        
        do {
            try transaction.setData(from: currentRoom, forDocument: docRef, merge: false)
        } catch {
            errorPointer?.pointee = error as NSError
        }
        
        return
    }
}

func removePlayer(room: GameRoom, userId: String) async throws {
    let db = Firestore.firestore()
    guard let roomId = room.id else { return }
    let docRef = db.collection("rooms").document(roomId)
    
    try await db.runTransaction { transaction, errorPointer in
        let newDoc: DocumentSnapshot
        do {
            newDoc = try transaction.getDocument(docRef)
        } catch {
            errorPointer?.pointee = error as NSError
            return
        }
        
        guard var currentRoom = try? newDoc.data(as: GameRoom.self) else {
            errorPointer?.pointee = NSError(domain: "GameRoom", code: 500, userInfo: [
                NSLocalizedDescriptionKey: "Failed to decode GameRoom"
            ])
            return
        }
        
        currentRoom.players.removeAll { $0.user.id == userId }
        
        do {
            try transaction.setData(from: currentRoom, forDocument: docRef, merge: false)
        } catch {
            errorPointer?.pointee = error as NSError
        }
        
        return
    }
}
