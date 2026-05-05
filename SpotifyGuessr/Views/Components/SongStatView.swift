import SwiftUI

struct SongStatView: View {
    let index: Int
    let track: Track
    let guessTime: Double
    let wasCorrect: Bool
    var showArtists: Bool = false

    var body: some View {
        HStack {
            Image(systemName: wasCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(wasCorrect ? .green : .red)
                .scaleEffect(1.5)
                .opacity(0.5)
                .padding(.trailing, 15)
            VStack(alignment: .leading) {
                Text(track.name ?? "Unknown Track")
                    .font(.body)
                if showArtists, let artists = track.artists, !artists.isEmpty{
                    Text(artists.displayNames)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(String(format: "%.2f", guessTime) + "s")
                .bold()
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical)
        .frame(height: 60)
        .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 10))
    }
}

#Preview("correct") {
    SongStatView(index: 0, track: testTracks.first!, guessTime: 3.35, wasCorrect: true, showArtists: true)
}

#Preview("wrong") {
    SongStatView(index: 0, track: testTracks.first!, guessTime: 3.35, wasCorrect: false, showArtists: true)
}

#Preview("no arist") {
    SongStatView(index: 0, track: testTracks.first!, guessTime: 3.35, wasCorrect: false, showArtists: false)
}



