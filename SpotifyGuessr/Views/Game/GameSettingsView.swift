import SwiftUI

enum GameMode: String, CaseIterable, Codable {
    case multipleChoice = "Multiple Choice"
    case freeResponse = "Free Response"
    
    var description: String {
        switch self {
        case .multipleChoice: return "Easy"
        case .freeResponse: return "Hard"
        }
    }
    
    var maxGuessCount: Int {
        switch self {
        case .multipleChoice: return 1
        case .freeResponse: return 3
        }
    }
}

struct GameSettingsView: View {
    @Binding var gameMode: GameMode
    @Binding var numberOfRounds: Int
    let disableButtons: Bool
    let numTracks: Int
    
    private var availableRoundOptions: [Int] {
        let options = [5, 10, 15]
        return options.filter { $0 <= numTracks }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Game Mode")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                
                Picker("Game Mode", selection: $gameMode) {
                    ForEach(GameMode.allCases, id: \.self) { mode in
                        Text("\(mode.rawValue) (\(mode.description))")
                            .tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .disabled(disableButtons)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Number of Rounds")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                
                if availableRoundOptions.isEmpty {
                    Text("Not enough tracks to play")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                } else {
                    Picker("Rounds", selection: $numberOfRounds) {
                        ForEach(availableRoundOptions, id: \.self) { count in
                            Text("\(count)").tag(count)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .disabled(disableButtons)
                }
            }
        }
    }
}

#Preview {
    GameSettingsView(
        gameMode: .constant(.multipleChoice),
        numberOfRounds: .constant(5),
        disableButtons: false,
        numTracks: 204
    )
}
