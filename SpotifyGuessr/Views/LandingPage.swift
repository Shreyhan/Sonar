import SwiftUI

struct LandingPage: View {
    var spotifyAuth = SpotifyAuthManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var spotifyInstalled = true
    private let corners: [UnitPoint] = [.topTrailing, .bottomLeading, .bottomTrailing, .topLeading]

    var body: some View {
        ZStack {
            PhaseAnimator(corners) { phase in
                RadialGradient(
                    colors: [.green.opacity(0.7), .black],
                    center: phase,
                    startRadius: 50,
                    endRadius: 400
                )
                .ignoresSafeArea()
            } animation: { _ in
                    .easeInOut(duration: 4.5)
            }

            Group {
                if !spotifyInstalled {
                    spotifyNotInstalledView
                } else if spotifyAuth.isAuthorized {
                    ContentView()
                } else {
                    signInView
                }
            }
        }
        .onAppear {
            spotifyInstalled = spotifyAuth.isSpotifyInstalled
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                spotifyInstalled = spotifyAuth.isSpotifyInstalled
            }
        }
    }
    
    private var spotifyNotInstalledView: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.red)

            Text("Spotify Required")
                .font(.largeTitle.bold())

            Text("Spotify is not installed")
                .font(.headline)
                .foregroundStyle(.red)

            Text("This app requires the Spotify app to play music. Please install it from the App Store and open it at least once, then come back here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: spotifyAuth.openSpotifyInAppStore) {
                Label("Get Spotify", systemImage: "arrow.down.app.fill")
            }
            .buttonStyle(.glassProminent)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 36)
        .glassEffect(.regular, in: .rect(cornerRadius: 15))
        .padding(.horizontal, 24)
    }

    private var signInView: some View {
        VStack(spacing: 20) {
            Text("Welcome to Spotify Guessr")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            
            Image(.spotifyGuessrLogo)
                .resizable().scaledToFit()
            
            Button(action: spotifyAuth.login) {
                HStack {
                    Text("Sign In with Spotify")
                    Image("SPOTIFY_LOGO")
                        .resizable()
                        .frame(width: 30, height: 30)
                }
            }
            .buttonStyle(.glassProminent)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 36)
        .glassEffect(.regular, in: .rect(cornerRadius: 15))
        .padding(.horizontal, 24)
    }
}

#Preview {
    LandingPage()
}
