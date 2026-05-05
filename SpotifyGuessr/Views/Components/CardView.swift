import SwiftUI

struct CardView: View {
    let source: any MediaItem
                  
    var body: some View {
        HStack {
            if let urlString: String = source.mediaImages.first?.url {
                let url = URL(string: urlString)
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 100, height: 100)
                } placeholder: {
                    ProgressView()
                        .frame(width: 100, height: 100)
                }
            } else {
                Image(systemName: source.placeholderIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .frame(width: 100, height: 100)
                    .foregroundStyle(.secondary)
            }
            
            VStack(alignment: .leading) {
                Text("\(source.name)")
                Text("\(source.totalTracks) tracks · \(source.owners)")              .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview("Album") {
    CardView(source: testAlbum)
}

#Preview("Playlist") {
    CardView(source: testPlaylist)
}
