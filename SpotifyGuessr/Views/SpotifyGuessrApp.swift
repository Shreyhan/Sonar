import SwiftUI
import SwiftData
import FirebaseCore
import FirebaseFirestore

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()

    return true
  }
}

@main
struct SpotifyGuessrApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var showLaunchScreen = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                LandingPage()
                    .onOpenURL { url in
                        SpotifyAuthManager.shared.handleRedirectURL(url)
                    }

                if showLaunchScreen {
                    LaunchScreenView(isFinished: $showLaunchScreen)
                        .transition(.opacity)
                }
            }
        }
        .modelContainer(for: [UserStatistics.self, FavoriteAlbum.self, FavoritePlaylist.self, RecentGame.self])
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                SpotifyAuthManager.shared.handleSceneDidBecomeActive()
                SpotifyAuthManager.shared.pause()
            } else if scenePhase == .background {
            }
        }
    }
}
