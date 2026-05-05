import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NextPage()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Home")
                }
            
            CreateRoomView()
                .tabItem {
                    Image(systemName: "figure.fencing")
                    Text("Multiplayer")
                }
            
            PlayView()
                .tabItem {
                    Image(systemName: "play.fill")
                    Text("Play")
                }
            
            ProfilePage()
                .tabItem {
                    Image(systemName: "person.fill")
                    Text("Profile")
                }
        }
    }
}

#Preview {
    ContentView()
}
