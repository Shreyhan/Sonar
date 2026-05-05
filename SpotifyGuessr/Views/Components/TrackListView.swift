import SwiftUI

struct TrackListView: View {
    let tracks: [Track]
    let isLoading: Bool
    var showArtists: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tracks")
                .font(.headline)
                .padding(.horizontal)

            if isLoading {
                ProgressView("Loading tracks...")
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                LazyVStack(alignment: .leading, spacing: 0) {
                    // .enumerated() pairs each track with its index (0, 1, 2...) so we can display track numbers
                    ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                        HStack {
                            Text("\(index + 1)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 24, alignment: .trailing)

                            VStack(alignment: .leading) {
                                Text(track.name ?? "Unknown Track")
                                    .font(.body)

                                if showArtists, let artists = track.artists, !artists.isEmpty {
                                    Text(artists.displayNames)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()

                            if let durationMs = track.durationMs {
                                let minutes = durationMs / 60000
                                let seconds = (durationMs % 60000) / 1000
                                Text(String(format: "%d:%02d", minutes, seconds))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }
}
#Preview("Loaded") {
    TrackListView(tracks: testTracks, isLoading: false, showArtists: true)
}

#Preview("Loading") {
    TrackListView(tracks: [], isLoading: true)
}

