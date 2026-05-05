//
//  UserStatsView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/20/26.
//

import SwiftUI

struct UserStatsView: View {
    var playedTracks: [Track]
    var times: [Double]
    var roundResults: [Bool]
    var showArtists: Bool
    var score: Int
    var correctGuesses: Int
    var streak: Int
    
    
    var body: some View {
        VStack(spacing: 16) {
            VStack {
                Text(isWin(score: score, numTracks: playedTracks.count) ? "You Win!" : "Game Over!")
                    .padding(.top, 25)
                    .foregroundStyle(isWin(score: score, numTracks: playedTracks.count) ? Color.green.opacity(0.9) : Color.red.opacity(0.9))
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
                    Text("Accuracy")
                    Text("\(playedTracks.isEmpty ? 0.0 : (Double(correctGuesses * 100) / Double(playedTracks.count)), specifier: "%.2f")%")
                        .bold()
                        .font(.title)
                }
                .padding()
                Divider()
                    .frame(height: 50)
                VStack(alignment: .center) {
                    Text("Streak")
                    Text("\(streak)")
                        .bold()
                        .font(.title)
                }
                .padding()
            }
            .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 25))
            
            
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 5) {
                    ForEach(Array(playedTracks.enumerated()), id: \.element.id) { index, track in
                        SongStatView(index: index, track: track, guessTime: times[index], wasCorrect: index < roundResults.count && roundResults[index], showArtists: showArtists)
                    }
                }
            }
            .padding()
        }
    }
}

#Preview {
    UserStatsView(playedTracks: testTracks, times: [3.76, 4.42, 8.12], roundResults: [true, false, true], showArtists: true, score: 2, correctGuesses: 4, streak: 50)
}
