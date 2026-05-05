import SwiftUI

struct CoverImageView: View {
    let urlString: String?
    var placeholderIcon: String = "music.note"

    var body: some View {
        if let urlString, let url = URL(string: urlString) {
            AsyncImage(url: url) { image in
                image
                    .resizable()
                    .scaledToFit()
            } placeholder: {
                ProgressView()
            }
            .frame(width: 200, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(radius: 4)
        } else {
            Image(systemName: placeholderIcon)
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)
                .frame(width: 200, height: 200)
                .foregroundStyle(.secondary)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
#Preview("With Image") {
    CoverImageView(urlString: "https://i.scdn.co/image/ab67616d0000b2733947563ab72783a0eca88fab")
}

#Preview("Placeholder") {
    CoverImageView(urlString: nil, placeholderIcon: "music.note.list")
}

