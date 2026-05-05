import Foundation
import Security
import SpotifyiOS

@MainActor
@Observable
class SpotifyAuthManager: NSObject, SPTSessionManagerDelegate, SPTAppRemoteDelegate, SPTAppRemotePlayerStateDelegate {
    
    static let shared = SpotifyAuthManager()
    
    // MARK: - Configuration
    
    private final let clientID: String
    private final let redirectURI = URL(string: "spotifyguessr://callback")
    private final let scope: SPTScope = [
        .appRemoteControl,
        .userReadPlaybackState,
        .userModifyPlaybackState,
        .userReadPrivate,
        .playlistReadPrivate,
        .userLibraryRead
    ]
    
    // MARK: - Spotify SDK
    
    private var sessionManager: SPTSessionManager
    private var appRemote: SPTAppRemote
    
    // MARK: - State
    
    private let sessionKey = "spotify_session"
    private var isActivatingSpotify = false
    private var hasAttemptedActivation = false
    
    public var isAuthorized = false
    public var isConnected = false
    
    var isSpotifyInstalled: Bool {
        guard let url = URL(string: "spotify://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }
    
    // MARK: - Init
    
    private override init() {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "SpotifyClientID") as? String else {
            fatalError("SpotifyClientID missing from Info.plist")
        }
        guard let redirect = redirectURI else {
            fatalError("Invalid redirect URI")
        }
        
        clientID = id
        let configuration = SPTConfiguration(clientID: id, redirectURL: redirect)
        // Ensures Spotify starts its AppRemote socket server after auth
        configuration.playURI = ""
        sessionManager = SPTSessionManager(configuration: configuration, delegate: nil)
        appRemote = SPTAppRemote(configuration: configuration, logLevel: .debug)
        super.init()
        
        sessionManager.delegate = self
        appRemote.delegate = self
        restoreSession()
    }
    
    // MARK: - Auth
    
    // Starts the Spotify OAuth login flow
    func login() {
        sessionManager.initiateSession(with: scope, options: .default, campaign: "landing-page")
    }
    
    // Handles the redirect URL from Spotify after auth or AppRemote activation
    func handleRedirectURL(_ url: URL) {
        let parameters = appRemote.authorizationParameters(from: url)
        if let token = parameters?[SPTAppRemoteAccessTokenKey] {
            appRemote.connectionParameters.accessToken = token
        }
        sessionManager.application(UIApplication.shared, open: url, options: [:])
    }
    
    func getAccessToken() -> String? {
        return sessionManager.session?.accessToken
    }
    
    // Clears session and disconnects
    func logout() {
        keychainDelete()
        isAuthorized = false
        isConnected = false
        disconnect()
    }
    
    func openSpotifyInAppStore() {
        if let url = URL(string: "itms-apps://apps.apple.com/app/spotify-music-and-podcasts/id324684580") {
            UIApplication.shared.open(url)
        }
    }
    
    // MARK: - AppRemote Connection
    
    // Attempts a direct connection to Spotify's local socket server
    func connect() {
        guard !appRemote.isConnected else { return }
        guard let token = getAccessToken() else { return }
        appRemote.connectionParameters.accessToken = token
        appRemote.connect()
    }
    
    // Disconnects from Spotify's AppRemote
    func disconnect() {
        if appRemote.isConnected {
            appRemote.disconnect()
        }
    }
    
    // Opens Spotify to start its AppRemote socket server
    private func activateSpotify() {
        guard !isActivatingSpotify else { return }
        guard let token = getAccessToken() else { return }
        isActivatingSpotify = true
        appRemote.connectionParameters.accessToken = token
        appRemote.authorizeAndPlayURI("")
    }
    
    // Ensures the AppRemote is connected, opens Spotify if needed
    func ensureConnected() {
        guard !appRemote.isConnected else { return }
        activateSpotify()
    }
    
    // Called when the app returns to foreground
    func handleSceneDidBecomeActive() {
        if isActivatingSpotify && isAuthorized && !appRemote.isConnected {
            connect()
        }
    }
    
    // Reconnects by opening Spotify to ensure socket server is running
    func reconnect() {
        hasAttemptedActivation = true
        activateSpotify()
    }
    
    // MARK: - Playback
    
    // Plays a track by URI
    func playTrack(uri: String) {
        guard appRemote.isConnected else { return }
        appRemote.playerAPI?.play(uri, callback: { _, error in
            if let error = error {
                print("Failed to play track: \(error.localizedDescription)")
            }
        })
    }
    
    // Plays a track and waits for Spotify to confirm playback started.
    // Waits until continuation.resume() is called turning play() into essentially an await func
    func playTrackAsync(uri: String) async {
        guard appRemote.isConnected else { return }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            appRemote.playerAPI?.play(uri, callback: { _, error in
                if let error = error {
                    print("Failed to play track: \(error.localizedDescription)")
                }
                continuation.resume()
            })
        }
    }
    
    // Pauses the current track
    func pause() {
        guard appRemote.isConnected else { return }
        appRemote.playerAPI?.pause()
    }
    
    // Resumes the current track from where it left off
    func resume() {
        guard appRemote.isConnected else { return }
        appRemote.playerAPI?.resume(nil)
    }
    
    // MARK: - Networking
    
    // Authenticated GET request to the Spotify Web API.
    // If the token has expired (401), automatically logs the user out.
    func fetch<T: Decodable>(_ url: URL) async throws -> T {
        guard let token = getAccessToken() else {
            throw NetworkingError.notAuthenticated
        }
        do {
            return try await Networking.fetchAuthenticated(url, token: token)
        } catch NetworkingError.httpError(statusCode: 401) {
            logout()
            throw NetworkingError.notAuthenticated
        }
    }
    
    // MARK: - Keychain
    
    // Base query used by all keychain operations, identifies the item by service (bundle ID) and account (session key)
    private var keychainQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "com.spotifyguessr",
            kSecAttrAccount as String: sessionKey
        ]
    }
    
    private func keychainSave(_ data: Data) {
        keychainDelete()
        var query = keychainQuery
        query[kSecValueData as String] = data
        SecItemAdd(query as CFDictionary, nil)
    }
    
    private func keychainLoad() -> Data? {
        var query = keychainQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else { return nil }
        return result as? Data
    }
    
    private func keychainDelete() {
        let secItemClasses = [
            kSecClassGenericPassword,
            kSecClassInternetPassword,
            kSecClassCertificate,
            kSecClassKey,
            kSecClassIdentity
        ]
        for itemClass in secItemClasses {
            let spec: [String: Any] = [kSecClass as String: itemClass]
            SecItemDelete(spec as CFDictionary)
        }
    }
    
    // MARK: - Session Persistence
    
    private func saveSession(_ session: SPTSession) {
        do {
            let data = try NSKeyedArchiver.archivedData(withRootObject: session, requiringSecureCoding: true)
            keychainSave(data)
        } catch {
            print("Failed to save session: \(error)")
        }
    }
    
    private func restoreSession() {
        guard let data = keychainLoad() else { return }
        do {
            if let session = try NSKeyedUnarchiver.unarchivedObject(ofClass: SPTSession.self, from: data) {
                sessionManager.session = session
                isAuthorized = !session.isExpired
            }
        } catch {
            print("Failed to restore session: \(error)")
        }
    }
    
    // MARK: - SPTSessionManagerDelegate
    
    func sessionManager(manager: SPTSessionManager, didInitiate session: SPTSession) {
        isAuthorized = true
        isActivatingSpotify = true   // Login opened Spotify — pause music once connected
        hasAttemptedActivation = true // Spotify is already running, don't open it again
        saveSession(session)
        connect()
    }
    
    func sessionManager(manager: SPTSessionManager, didFailWith error: any Error) {
        print("Session failed: \(error)")
    }
    
    // MARK: - SPTAppRemoteDelegate
    
    func appRemoteDidEstablishConnection(_ appRemote: SPTAppRemote) {
        let wasActivating = isActivatingSpotify
        isConnected = true
        isActivatingSpotify = false
        hasAttemptedActivation = false
        appRemote.playerAPI?.delegate = self
        
        // Immediately pause any playback triggered by authorizeAndPlayURI
        if wasActivating {
            appRemote.playerAPI?.pause(nil)
        }
    }
    
    func appRemote(_ appRemote: SPTAppRemote, didFailConnectionAttemptWithError error: (any Error)?) {
        isConnected = false
        isActivatingSpotify = false
        
        if isAuthorized && !hasAttemptedActivation {
            hasAttemptedActivation = true
            activateSpotify()
        }
    }
    
    func appRemote(_ appRemote: SPTAppRemote, didDisconnectWithError error: (any Error)?) {
        isConnected = false
    }
    
    // MARK: - SPTAppRemotePlayerStateDelegate
    
    func playerStateDidChange(_ playerState: any SPTAppRemotePlayerState) {
        // no op
    }
}
