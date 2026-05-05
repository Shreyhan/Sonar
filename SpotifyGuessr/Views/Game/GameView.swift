import SwiftUI
import Combine
import SwiftData
import Firebase
import FirebaseFirestore

struct GameView: View {

    // MARK: - Properties

    let title: String
    let imageURL: String?
    let allTracks: [Track]
    let roundsPerGame: Int
    let gameMode: GameMode
    var blurCoverImage: Bool
    let mediaSource: any MediaItem

    // MARK: - Game Settings

    @State var skipPenalty = 5
    @State var wrongPenalty = 0
    @State var correctReward = 1
    @State var timeLimit = 10.0

    // MARK: - Round State

    @State private var usedTrackIDs: Set<String> = []
    @State private var randomTracks: [Track] = []
    @State private var playedTracks: [Track] = []
    @State private var roundResults: [Bool] = []
    @State private var lastRoundCorrect = false
    @State private var correctAnswer: Track? = nil
    @State private var selectedTrack: Track? = nil
    @State private var answerSelected = false
    @State private var currentRoundImageURL: String?
    @State private var status = "What song is playing?"
    @State private var score = 0
    @State private var gameOver = false
    @State private var playAgain = false
    @State private var roundTransitioning = false
    @State private var roundsPlayed = 0
    @State private var guessCount: Int = 0
    @State private var userGuess = ""
    @State private var showFieldAnimation = false
    @FocusState private var userGuessFocused: Bool

    // MARK: - Timer State

    @State private var timeTaken = 0.0
    @State private var timeLeft = 1.0
    @State private var timerActive = false
    @State private var times: [Double] = []
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    // MARK: - Countdown State

    @State private var roundID = UUID()
    @State private var showCountdown = true
    @State private var countdownTimeRemaining = 4.0
    @State private var showQuitCountdown = false
    @State private var quitTimeRemaining = 10.0
    let quitTimer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    // MARK: - Environment & Statistics

    @Environment(\.scenePhase) var scenePhase
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) var context
    @State private var correctGuesses = 0
    @State private var incorrectGuesses = 0
    
    // MARK: - Multiplayer stuff
    var userId: String = ""
    @State var room: GameRoom?
    var gameSeed: Int? = nil

    // MARK: - Game Flow

    func restartGame() {
        times = []
        playedTracks = []
        roundResults = []
        score = 0
        correctGuesses = 0
        incorrectGuesses = 0
        gameOver = false
        roundsPlayed = 0
        usedTrackIDs.removeAll()
        beginCountdown()
    }
    
    func nextRound() {
        guard !roundTransitioning else { return }
        roundTransitioning = true
        
        times.append(timeTaken)
        if let correct = correctAnswer {
            playedTracks.append(correct)
        }
        roundResults.append(lastRoundCorrect)
        lastRoundCorrect = false
        roundsPlayed += 1
        
        Task {
            if var currentRoom = room, let i = currentRoom.players.firstIndex(where: { $0.id == userId }) {
                var updatedPlayer = currentRoom.players[i]
                updatedPlayer.averageGuessTime = arrayAverage(times)
                updatedPlayer.score = score
                updatedPlayer.currentRound = roundsPlayed
                room = currentRoom
                try? await updatePlayer(room: currentRoom, updatedPlayer: updatedPlayer)
            }
        }
        
        if roundsPlayed >= roundsPerGame {
            SpotifyAuthManager.shared.pause()
            gameOver = true
            roundTransitioning = false
            return
        }
        
        Task {
            try? await Task.sleep(for: .seconds(0.5))
            startRound()
            roundTransitioning = false
        }
    }
    
    // Selects tracks and sets up round data without starting the timer
    func prepareRound() {
        answerSelected = false
        status = "What song is playing?"
        guessCount = 0
        timeTaken = 0
        timeLeft = 1.0
        randomTracks.removeAll()
        correctAnswer = nil
        selectedTrack = nil
        roundID = UUID()
        
        let availableTracks = allTracks.filter { track in
            guard let id = track.id else { return false }
            return !usedTrackIDs.contains(id)
        }
        
        var seed: UInt64? = nil
        
        if let gameSeed {
            seed = UInt64(abs(gameSeed - roundsPlayed))
        }
        
        guard let chosen = shuffleTracks(availableTracks, seed: seed).first else { return }
        if let chosenID = chosen.id {
            usedTrackIDs.insert(chosenID)
        }
        
        // Pick 3 other tracks (can be previously used) to fill out the choices
        var otherTracks = allTracks.filter { $0.id != chosen.id }
        otherTracks = Array(shuffleTracks(otherTracks, seed: seed).prefix(3))
        randomTracks = shuffleTracks(Array(otherTracks) + [chosen], seed: seed)
        correctAnswer = chosen
        currentRoundImageURL = chosen.album?.images.first?.url ?? imageURL
    }
    
    // First round: play track, wait for playback, then start countdown
    func beginCountdown() {
        prepareRound()
        showCountdown = true
        countdownTimeRemaining = 4.0
        Task {
            await SpotifyAuthManager.shared.playTrackAsync(uri: correctAnswer?.uri ?? "")
        }
    }
    
    // Subsequent rounds: no countdown, just start
    func startRound() {
        prepareRound()
        timerActive = true
        SpotifyAuthManager.shared.playTrack(uri: correctAnswer?.uri ?? "")
    }
    
    // MARK: - Answer Handling

    func trackSelected(_ track: Track) {
        timerActive = false
        answerSelected = true
        if track.id == correctAnswer?.id {
            status = "Good job! Keep going!"
            score += correctReward
            correctGuesses += 1
            lastRoundCorrect = true
        } else {
            status = "Wrong answer! Try again."
            score -= wrongPenalty
            incorrectGuesses += 1
        }
        
        guessCount += 1
        
        nextRound()
    }
    
    func normalized(_ text: String?) -> String {
        if let text = text {
            return text
                .lowercased()
                .filter { $0.isLetter || $0.isNumber }
        } else {
            return ""
        }
    }
    
    func trackInputted(_ track: String) {
        answerSelected = true
        if normalized(track) == normalized(correctAnswer?.name) {
            timerActive = false
            status = "Good job! Keep going!"
            score += correctReward
            correctGuesses += 1
            lastRoundCorrect = true
            nextRound()
        } else if track == "" {
            withAnimation {
                showFieldAnimation = true
            } completion: {
                showFieldAnimation = false
            }
        } else {
            score -= wrongPenalty
            incorrectGuesses += 1
            guessCount += 1
            
            if (gameMode.maxGuessCount - guessCount) <= 0 {
                status = "Wrong answer! No guesses left."
                nextRound()
            } else {
                Task {
                    status = "Wrong answer! Try again."
                    try? await Task.sleep(for: .seconds(0.5))
                    status = "What song is playing?"
                }
            }
        }
        userGuess = ""
//        userGuessFocused = false
    }
    
    func skip() {
        timerActive = false
        status = "Track Skipped!"
        score -= skipPenalty
        userGuess = ""
        userGuessFocused = false
        nextRound()
    }
    
    func timeOver() {
        timerActive = false
        status = "No Time Left!"
        score -= wrongPenalty
        userGuess = ""
        timeTaken -= 0.01 // accounts for the extra 0.01 after timer has been detected to meet the end
//        userGuessFocused = false
        nextRound()
    }
    
    // MARK: - Statistics

    func recordGameStatistics() {
        Task {
            if let user = await getUser() {
                await recordGame(
                    for: user,
                    in: context,
                    correctGuesses: correctGuesses,
                    incorrectGuesses: incorrectGuesses,
                    score: score,
                    mediaSource: mediaSource,
                    times: times,
                    perfect: correctGuesses == roundsPlayed
                )
            }
        }
    }
    
    // MARK: - Body

    var body: some View {
        ZStack {
            VStack {
                if let urlString = currentRoundImageURL,
                   let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                        image.image?
                            .resizable()
                            .scaledToFit()
                            .frame(width: 250, height: 250)
                            .blur(radius: blurCoverImage ? 75 * timeLeft : 0)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .id(roundID)
                } else {
                    ProgressView()
                }
                
                VStack {
                    Text(status)
                        .font(.title)
                    if gameMode.maxGuessCount > 1 {
                        Text("\(gameMode.maxGuessCount - guessCount) guesses remaining!")
                            .font(.caption)
                        
                    }
                }
                
                VStack(alignment: .leading) {
                    ProgressView(value: timeLeft)
                        .tint(Color(hue: timeLeft * 0.33, saturation: 0.9, brightness: 0.9))
                    Text("\(Int(timeLeft * timeLimit))s remaining")
                        .font(.caption2)
                }
                .padding()
                
                
                switch gameMode {
                case .multipleChoice:
                    VStack(spacing: 12) {
                        ScrollView {
                            ForEach(randomTracks) { track in
                                AnswerTrackButton(
                                    track: track,
                                    isCorrect: track.id == correctAnswer?.id,
                                    answerSelected: $answerSelected,
                                    selectedTrack: $selectedTrack
                                )
                            }
                        }
                    }
                    .id(roundID)
                    .padding(.horizontal)
                    .onChange(of: selectedTrack?.id) { _, newValue in
                        if let newValue, let track = randomTracks.first(where: { $0.id == newValue }) {
                            trackSelected(track)
                        }
                    }
                    
                case .freeResponse:
                    VStack(spacing: 12) {
                        HStack {
                            TextField("Input an album track name", text: $userGuess)
                                .focused($userGuessFocused)
                            Button("", systemImage: "paperplane.fill") {
                                trackInputted(userGuess)
                            }
                        }
                        .padding()
                        .glassEffect(.clear.interactive())
                    }
                    .id(roundID)
                    .padding(.horizontal)
                }
            }
            
            if showCountdown {
                let secondsLeft = Int(ceil(countdownTimeRemaining))
                
                Color.black.opacity(0.8)
                    .ignoresSafeArea()
                
                Text(secondsLeft > 1 ? "\(secondsLeft - 1)" : "Go!")
                    .font(.system(size: 80, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .scaleEffect(secondsLeft <= 1 ? 1.3 : 1.0)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.easeInOut(duration: 0.3), value: secondsLeft)
            }
            
            if showQuitCountdown {
                Color.black.opacity(0.8)
                    .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    Text("Quitting in")
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    Text("\(Int(ceil(quitTimeRemaining)))")
                        .font(.system(size: 80, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.easeInOut(duration: 0.3), value: Int(ceil(quitTimeRemaining)))
                    
                    Text("Your progress will be lost.")
                        .font(.subheadline)
                        .foregroundStyle(.white)
                    
                    HStack(spacing: 16) {
                        Button {
                            showQuitCountdown = false
                            dismiss()
                        } label: {
                            Text("Quit Now")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 14)
                                .background(.red)
                                .clipShape(Capsule())
                        }
                        
                        Button {
                            showQuitCountdown = false
                            timerActive = true
                            SpotifyAuthManager.shared.resume()
                        } label: {
                            Text("Keep Playing")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 14)
                                .background(.green)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
        .toolbar(showCountdown || showQuitCountdown ? .hidden : .visible, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            beginCountdown()
        }
        .onDisappear {
            SpotifyAuthManager.shared.pause()
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background {
                timerActive = false
                SpotifyAuthManager.shared.pause()
                dismiss()
            } else if scenePhase == .active && !showCountdown && !showQuitCountdown {
                timerActive = true
            }
        }
        .onReceive(timer) { time in
            guard timerActive else { return }
            
            timeLeft = max(0, 1 - (timeTaken / timeLimit))
            
            if timeLeft <= 0 && gameOver == false {
                timeOver()
            } else {
                timeTaken += 0.01
            }
        }
        .onReceive(quitTimer) { _ in
            if showCountdown {
                countdownTimeRemaining -= 0.01
                if countdownTimeRemaining <= 0 {
                    showCountdown = false
                    timerActive = true
                }
            }
            
            if showQuitCountdown {
                quitTimeRemaining -= 0.01
                if quitTimeRemaining <= 0 {
                    showQuitCountdown = false
                    dismiss()
                }
            }
        }
        .navigationBarTitle(title)
        .navigationSubtitle("Score: \(score)")
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    SpotifyAuthManager.shared.pause()
                    quitTimeRemaining = 10.0
                    showQuitCountdown = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark")
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                }
            }
            if gameMode == .freeResponse {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        skip()
                    } label: {
                        VStack {
                            Text("Skip")
                            Text("(-\(skipPenalty))")
                        }
                        .padding()
                        .font(.subheadline.bold())
                        .foregroundStyle(.red)
                    }
                }
            }
        }
        .sheet(isPresented: $gameOver, onDismiss: {
            if playAgain {
                // if not in multiplayre mode
                if room == nil {
                    restartGame()
                } else {
                    dismiss()
                }
                playAgain = false
            } else {
                if let room = room, let roomId = room.id {
                    if userId == room.hostId {
                        dismiss()
                        Task {
                            try? await deleteRoom(roomId: roomId)
                        }
                    } else {
                        dismiss()
                    }
                }
                dismiss()
            }
        }) {
            GameStatsView(
                playedTracks: playedTracks,
                times: times,
                roundResults: roundResults,
                showArtists: true,
                score: score,
                correctGuesses: correctGuesses,
                gameOver: $gameOver,
                playAgain: $playAgain,
                room: room
            )
            .presentationBackground(Color.black.opacity(0.75))
            .onAppear {
                recordGameStatistics()
            }
        }
    }
}

#Preview {
    GameView(title: "Test Album", imageURL: nil, allTracks: [], roundsPerGame: 5, gameMode: .multipleChoice, blurCoverImage: false, mediaSource: testAlbum)
}
