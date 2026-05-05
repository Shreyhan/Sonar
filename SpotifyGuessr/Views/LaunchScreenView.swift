import SwiftUI

struct LaunchScreenView: View {
    @Binding var isFinished: Bool
    @State private var rotation: Double = 0

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            Image("SpotifyGuessrLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 200, height: 200)
                .rotationEffect(.degrees(rotation))
        }
        .onAppear {
            withAnimation(.linear(duration: 1.1)) {
                rotation = 360
            } completion: {
                withAnimation {
                    isFinished = false
                }
            }
        }
    }
}
