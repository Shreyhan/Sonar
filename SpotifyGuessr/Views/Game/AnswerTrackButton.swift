import SwiftUI

struct AnswerTrackButton: View {
    let track: Track
    let isCorrect: Bool
    let duration = 0.125
    @Binding var answerSelected: Bool
    @Binding var selectedTrack: Track?
    
    @State private var isCorrectColor = false
    @State private var isWrongColor = false
    @State private var jiggleTrigger = false
    @State private var isAnimating = false
    
    var body: some View {
        PhaseAnimator([0, 5, -5, 5, 0], trigger: jiggleTrigger) { phase in
            Text(track.name ?? "Error")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isWrongColor ? Color.red : (isCorrectColor ? Color.green : Color(.systemGray6)))
                .clipShape(Capsule())
                .rotationEffect(.degrees(Double(phase)))
                .onChange(of: phase) { oldVal, newVal in
                    if newVal == 0 && oldVal != 0 {
                        isWrongColor = false
                        isAnimating = false
                        selectedTrack = track
                    }
                }
        } animation: { _ in
            .spring(duration: duration)
        }
        .allowsHitTesting(!answerSelected)
        .onTapGesture {
            answerSelected = true
            if !isCorrect {
                isAnimating = true
                isWrongColor = true
                jiggleTrigger.toggle()
            } else {
                isCorrectColor = true
                selectedTrack = track
            }
        }
    }
}
